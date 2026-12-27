import argparse
import logging
import os
import sys

import psycopg
from confluent_kafka import Producer


logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(message)s",
)
log = logging.getLogger(__name__)


def database_dsn():
    return (
        f"host={os.getenv('PGHOST', 'postgres')} "
        f"port={os.getenv('PGPORT', '5432')} "
        f"dbname={os.getenv('PGDATABASE', 'airline_ops')} "
        f"user={os.getenv('PGUSER', 'airline_app')} "
        f"password={os.getenv('PGPASSWORD', 'local_dev_only_change_me')}"
    )


def claim_dead_letter(conn, dead_letter_id, recover_stale_after_seconds=None):
    row = conn.execute(
        """
        UPDATE dead_letter_events
        SET replay_status = 'IN_PROGRESS',
            replay_attempts = replay_attempts + 1,
            replay_started_at = now(),
            replay_error = NULL
        WHERE dead_letter_id = %s
          AND (
                replay_status IN ('PENDING', 'FAILED')
                OR (
                    %s::integer IS NOT NULL
                    AND replay_status = 'IN_PROGRESS'
                    AND COALESCE(replay_started_at, failed_at)
                        < now() - (%s::integer * interval '1 second')
                )
          )
        RETURNING dead_letter_id, source_topic, message_key,
                  original_message, replay_attempts
        """,
        (
            dead_letter_id,
            recover_stale_after_seconds,
            recover_stale_after_seconds,
        ),
    ).fetchone()
    return row


def mark_failed(conn, dead_letter_id, error):
    conn.execute(
        """
        UPDATE dead_letter_events
        SET replay_status = 'FAILED',
            replay_started_at = NULL,
            replay_error = %s
        WHERE dead_letter_id = %s
          AND replay_status = 'IN_PROGRESS'
        """,
        (str(error)[:4000], dead_letter_id),
    )


def main():
    parser = argparse.ArgumentParser(
        description="Republish one dead-letter message to its original Kafka topic."
    )
    parser.add_argument("dead_letter_id", type=int)
    parser.add_argument(
        "--recover-stale-after-seconds",
        type=int,
        default=None,
        help="Explicitly allow reclaiming IN_PROGRESS records older than this age.",
    )
    args = parser.parse_args()

    if (
        args.recover_stale_after_seconds is not None
        and args.recover_stale_after_seconds < 900
    ):
        parser.error("Stale recovery threshold must be at least 900 seconds.")

    with psycopg.connect(database_dsn()) as conn:
        row = claim_dead_letter(
            conn,
            args.dead_letter_id,
            args.recover_stale_after_seconds,
        )

    if row is None:
        log.error(
            "Dead-letter %s was not found, is not eligible, or is currently claimed.",
            args.dead_letter_id,
        )
        return 2

    dead_letter_id, topic, key, value, attempts = row

    if value is None:
        with psycopg.connect(database_dsn()) as conn:
            mark_failed(conn, dead_letter_id, "Original message is NULL")
        log.error("Dead-letter %s has no original message.", dead_letter_id)
        return 1

    delivered = []

    def on_delivery(error, message):
        if error:
            delivered.append(("error", str(error)))
        else:
            delivered.append(
                ("success", message.topic(), message.partition(), message.offset())
            )

    producer = Producer(
        {"bootstrap.servers": os.getenv("KAFKA_BOOTSTRAP_SERVERS", "redpanda:9092")}
    )

    try:
        producer.produce(
            topic=topic,
            key=key.encode("utf-8") if key is not None else None,
            value=value.encode("utf-8"),
            callback=on_delivery,
        )
        remaining = producer.flush(30)

        if remaining != 0 or not delivered or delivered[0][0] != "success":
            detail = delivered[0][1] if delivered else "Delivery timed out"
            raise RuntimeError(detail)

        _, delivered_topic, partition, offset = delivered[0]

        with psycopg.connect(database_dsn()) as conn:
            conn.execute(
                """
                UPDATE dead_letter_events
                SET replay_status = 'PUBLISHED',
                    replay_started_at = NULL,
                    replayed_at = now(),
                    replayed_topic = %s,
                    replayed_partition = %s,
                    replayed_offset = %s,
                    replay_error = NULL
                WHERE dead_letter_id = %s
                  AND replay_status = 'IN_PROGRESS'
                """,
                (delivered_topic, partition, offset, dead_letter_id),
            )

        log.info(
            "Dead-letter %s published to %s partition=%s offset=%s attempt=%s",
            dead_letter_id,
            delivered_topic,
            partition,
            offset,
            attempts,
        )
        return 0

    except Exception as exc:
        with psycopg.connect(database_dsn()) as conn:
            mark_failed(conn, dead_letter_id, exc)
        log.exception("Replay failed for dead-letter %s", dead_letter_id)
        return 1


if __name__ == "__main__":
    sys.exit(main())
