import json
import logging
import os
import signal
import sys
import time
from uuid import UUID

import psycopg
from confluent_kafka import Consumer, KafkaError

logging.basicConfig(
    level=os.getenv("LOG_LEVEL", "INFO"),
    format="%(asctime)s %(levelname)s %(message)s",
)
log = logging.getLogger("airline-consumer")

PG_DSN = (
    f"host={os.getenv('PGHOST', 'postgres')} "
    f"port={os.getenv('PGPORT', '5432')} "
    f"dbname={os.getenv('PGDATABASE', 'airline_ops')} "
    f"user={os.getenv('PGUSER', 'airline_app')} "
    f"password={os.environ['PGPASSWORD']}"
)

TOPIC = os.getenv("KAFKA_TOPIC", "airline.public.outbox_events")
GROUP_ID = os.getenv("KAFKA_GROUP_ID", "airline-flight-projection-v1")

SUPPORTED_EVENTS = {"FlightCreated", "FlightStatusChanged"}

running = True


def stop_handler(signum, frame):
    global running
    running = False


signal.signal(signal.SIGTERM, stop_handler)
signal.signal(signal.SIGINT, stop_handler)


def decode_event(raw):
    """Decode a Debezium JSON envelope into an outbox event."""
    envelope = json.loads(raw)

    # Kafka Connect JSON converter may wrap the Debezium payload.
    if isinstance(envelope, dict) and "payload" in envelope:
        envelope = envelope["payload"]

    if not isinstance(envelope, dict):
        raise ValueError("Unexpected Debezium envelope")

    if envelope.get("op") == "d":
        return None

    after = envelope.get("after")
    if after is None:
        return None

    payload = after.get("payload")
    if isinstance(payload, str):
        payload = json.loads(payload)
    elif payload is None:
        payload = {}
    elif not isinstance(payload, dict):
        raise ValueError("Outbox payload must be a JSON object")

    return {
        "event_id": str(UUID(str(after["event_id"]))),
        "aggregate_type": after["aggregate_type"],
        "aggregate_id": str(UUID(str(after["aggregate_id"]))),
        "aggregate_version": int(after["aggregate_version"]),
        "event_type": after["event_type"],
        "created_at": after["created_at"],
        "payload": payload,
    }


def apply_event(conn, event):
    """
    Persist event deduplication and projection changes in one DB transaction.
    Return APPLIED, IGNORED, or DUPLICATE.
    """
    with conn.transaction():
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT event_id
                FROM processed_events
                WHERE event_id = %s
                """,
                (event["event_id"],),
            )
            if cur.fetchone():
                return "DUPLICATE"

            cur.execute(
                """
                INSERT INTO processed_events (
                    event_id, aggregate_type, aggregate_id,
                    aggregate_version, event_type, processing_status
                )
                VALUES (%s, %s, %s, %s, %s, %s)
                ON CONFLICT DO NOTHING
                RETURNING event_id
                """,
                (
                    event["event_id"],
                    event["aggregate_type"],
                    event["aggregate_id"],
                    event["aggregate_version"],
                    event["event_type"],
                    "IGNORED" if event["event_type"] not in SUPPORTED_EVENTS else "APPLIED",
                ),
            )

            if cur.fetchone() is None:
                raise RuntimeError(
                    "Conflicting event ID or aggregate version: "
                    f"{event['aggregate_id']} v{event['aggregate_version']}"
                )

            if event["event_type"] not in SUPPORTED_EVENTS:
                log.warning("Ignoring unsupported event type: %s", event["event_type"])
                return "IGNORED"

            aggregate_id = event["aggregate_id"]
            version = event["aggregate_version"]
            payload = event["payload"]

            cur.execute(
                """
                SELECT latest_event_sequence
                FROM flight_status_projection
                WHERE flight_id = %s
                FOR UPDATE
                """,
                (aggregate_id,),
            )
            current = cur.fetchone()

            if event["event_type"] == "FlightCreated":
                if version != 1:
                    raise RuntimeError(
                        f"FlightCreated must be version 1, got {version}"
                    )
                if current is not None:
                    raise RuntimeError(
                        f"FlightCreated projection already exists: {aggregate_id}"
                    )
                status = payload.get("flight_status", "SCHEDULED")

                cur.execute(
                    """
                    INSERT INTO flight_status_projection (
                        flight_id, current_status,
                        latest_event_sequence, last_event_time_utc
                    )
                    VALUES (%s, %s, %s, %s)
                    """,
                    (aggregate_id, status, version, event["created_at"]),
                )

            elif event["event_type"] == "FlightStatusChanged":
                if current is None:
                    raise RuntimeError(
                        f"Missing FlightCreated projection for {aggregate_id}"
                    )
                expected = current[0] + 1
                if version != expected:
                    raise RuntimeError(
                        f"Version gap/out-of-order event for {aggregate_id}: "
                        f"expected {expected}, received {version}"
                    )

                status = payload.get("flight_status") or payload.get("status")
                if not status:
                    raise ValueError("FlightStatusChanged requires flight_status")

                cur.execute(
                    """
                    UPDATE flight_status_projection
                    SET current_status = %s,
                        latest_event_sequence = %s,
                        last_event_time_utc = %s,
                        projection_updated_at = now()
                    WHERE flight_id = %s
                    """,
                    (status, version, event["created_at"], aggregate_id),
                )

    return "APPLIED"




def record_failure(conn, msg, error, max_attempts=5):
    """Persist a failed Kafka message and dead-letter it after max_attempts."""
    topic = msg.topic()
    partition = msg.partition()
    offset = msg.offset()
    raw_value = msg.value().decode("utf-8", errors="replace") if msg.value() else None
    message_key = msg.key().decode("utf-8", errors="replace") if msg.key() else None

    with conn.transaction():
        with conn.cursor() as cur:
            cur.execute(
                """
                INSERT INTO consumer_message_failures (
                    source_topic, source_partition, source_offset,
                    attempts, last_error_type, last_error_message
                )
                VALUES (%s, %s, %s, 1, %s, %s)
                ON CONFLICT (source_topic, source_partition, source_offset)
                DO UPDATE SET
                    attempts = consumer_message_failures.attempts + 1,
                    last_error_type = EXCLUDED.last_error_type,
                    last_error_message = EXCLUDED.last_error_message,
                    last_failed_at = now()
                RETURNING attempts
                """,
                (topic, partition, offset, type(error).__name__, str(error)),
            )
            attempts = cur.fetchone()[0]

            if attempts >= max_attempts:
                cur.execute(
                    """
                    INSERT INTO dead_letter_events (
                        source_topic, source_partition, source_offset,
                        message_key, original_message, attempts,
                        error_type, error_message
                    )
                    VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
                    ON CONFLICT (source_topic, source_partition, source_offset)
                    DO NOTHING
                    """,
                    (
                        topic, partition, offset, message_key, raw_value,
                        attempts, type(error).__name__, str(error),
                    ),
                )

    return attempts


def main():
    consumer = Consumer({
        "bootstrap.servers": os.getenv(
            "KAFKA_BOOTSTRAP_SERVERS", "redpanda:9092"
        ),
        "group.id": GROUP_ID,
        "auto.offset.reset": os.getenv("AUTO_OFFSET_RESET", "earliest"),
        "enable.auto.commit": False,
        "enable.auto.offset.store": False,
    })

    # Wait for PostgreSQL to become available.
    for attempt in range(30):
        try:
            conn = psycopg.connect(PG_DSN)
            break
        except psycopg.OperationalError:
            if attempt == 29:
                raise
            log.warning("Waiting for PostgreSQL (%s/30)", attempt + 1)
            time.sleep(2)

    consumer.subscribe([TOPIC])
    log.info("Subscribed to %s with group %s", TOPIC, GROUP_ID)

    try:
        while running:
            msg = consumer.poll(1.0)
            if msg is None:
                continue
            if msg.error():
                if msg.error().code() == KafkaError._PARTITION_EOF:
                    continue
                raise RuntimeError(str(msg.error()))

            if msg.value() is None:
                log.warning("Received tombstone; skipping")
                consumer.commit(message=msg, asynchronous=False)
                continue

            attempts = 0

            while True:
                try:
                    event = decode_event(msg.value().decode("utf-8"))

                    if event is None:
                        log.info("Skipping delete or empty Debezium record")
                        break

                    result = apply_event(conn, event)

                    # Controlled failure injection: DB committed, Kafka offset not committed.
                    fail_event_id = os.getenv("FAIL_AFTER_DB_COMMIT_EVENT_ID")
                    if result == "APPLIED" and fail_event_id == event["event_id"]:
                        log.error(
                            "FAILPOINT: database committed event %s; exiting before Kafka offset commit",
                            event["event_id"],
                        )
                        os._exit(86)

                    log.info(
                        "%s event=%s type=%s aggregate=%s version=%s",
                        result,
                        event["event_id"],
                        event["event_type"],
                        event["aggregate_id"],
                        event["aggregate_version"],
                    )
                    break

                except (psycopg.OperationalError, psycopg.InterfaceError):
                    log.exception(
                        "PostgreSQL unavailable; retrying without committing Kafka offset"
                    )
                    try:
                        conn.close()
                    except Exception:
                        pass

                    time.sleep(5)
                    conn = psycopg.connect(PG_DSN)

                except Exception as exc:
                    attempts = record_failure(conn, msg, exc, max_attempts=5)

                    log.exception(
                        "Message processing failed; attempt %s/5",
                        attempts,
                    )

                    if attempts >= 5:
                        log.error(
                            "Message sent to dead-letter table: topic=%s partition=%s offset=%s",
                            msg.topic(), msg.partition(), msg.offset(),
                        )
                        break

                    time.sleep(min(2 ** (attempts - 1), 16))

            # Offset commit is deliberately outside the processing exception handler.
            # If it fails, the message can be replayed safely.
            consumer.commit(message=msg, asynchronous=False)

    finally:
        consumer.close()
        conn.close()
        log.info("Consumer stopped")


if __name__ == "__main__":
    try:
        main()
    except Exception:
        log.exception("Consumer failed; message offset was not committed")
        sys.exit(1)
