# Dead-Letter Handling and Recovery

## 1. Purpose and Scope

This runbook defines the operational procedures for investigating, managing,
and recovering messages that repeatedly fail during consumption from Kafka.

It covers:
- Persistent tracking of consumer processing failures.
- Dead-letter message storage.
- Controlled replay of failed messages.
- Recovery of stale replay claims.
- Verification of successful event processing.
- Operational limitations and duplicate-delivery protection.

This procedure applies to the local Airline Operations Data Platform,
using PostgreSQL, Redpanda (Kafka-compatible), Debezium, and the Python consumer.

## 2. Architecture and Processing Guarantees

The consumer follows an at-least-once delivery model.

The processing flow is:

1. The consumer reads an event from Kafka.
2. It decodes the Debezium message.
3. It applies the event and records its processing result in PostgreSQL
   within the same database transaction.
4. After the database transaction succeeds, it commits the Kafka offset.
5. If processing repeatedly fails, the message is recorded in the
   dead-letter tables and the consumer advances past that message.

The `processed_events` table provides database-backed idempotency.
It prevents an already-applied event from applying its business effect again.

The `consumer_message_failures` table tracks retry attempts by source topic,
partition, and offset.

The `dead_letter_events` table stores the original message and its failure
details so that an operator can investigate and replay it later.

### Delivery guarantee

This implementation does not claim global exactly-once processing.

Kafka publication and PostgreSQL transactions are separate operations.
A failure between them can result in duplicate message delivery.

The consumer therefore relies on idempotent database processing rather
than assuming that duplicate delivery cannot happen.

## 3. Responsibilities

### Consumer

- Process valid events.
- Apply database changes transactionally.
- Track processing failures.
- Retry transient failures with backoff.
- Move messages that exceed the retry threshold to dead-letter storage.
- Commit offsets only after successful processing or durable dead-letter handling.

### Operator

- Inspect failed messages and their error details.
- Identify and correct the root cause before replay.
- Ensure no active replay process owns a record before stale recovery.
- Trigger replay for eligible records.
- Verify publication and downstream application.
- Record significant incidents and corrective actions.

## 4. Out of Scope

This runbook does not define:
- Production incident escalation policies.
- Automatic replay of all dead-letter messages.
- Cross-system distributed transactions.
- A guarantee of exactly-once delivery across Kafka and PostgreSQL.
- Production access-control or secret-management procedures.

## 5. Inspect Failed Messages

Inspect persistent processing failures:

```sql
SELECT
    source_topic,
    source_partition,
    source_offset,
    attempts,
    last_error_type,
    last_error_message,
    first_failed_at,
    last_failed_at
FROM consumer_message_failures
ORDER BY last_failed_at DESC;
```

Inspect dead-letter records:

```sql
SELECT
    dead_letter_id,
    source_topic,
    source_partition,
    source_offset,
    attempts,
    error_type,
    error_message,
    replay_status,
    replay_attempts,
    replay_started_at,
    replayed_at,
    replay_error
FROM dead_letter_events
ORDER BY dead_letter_id;
```

Investigate the root cause before attempting recovery.

## 6. Replay a Dead-Letter Message

From the project root, execute:

```powershell
docker compose run --rm --no-deps --entrypoint python consumer -m src.replay_dead_letter 1
```

Replace `1` with the actual dead-letter ID.

Eligible records have status `PENDING` or `FAILED`.

Expected behavior:
1. The replay utility claims the record.
2. It republishes the original message to its original Kafka topic.
3. It preserves the original Kafka message key.
4. It records the resulting topic, partition, and offset.
5. It marks the record `PUBLISHED`.

Exit codes:

- `0`: successful publication.
- `1`: replay failure.
- `2`: record not found, ineligible, or currently claimed.

Already-published records cannot be replayed through the normal command.

## 7. Recover a Stale Replay Claim

A process can stop after claiming a record, leaving it in `IN_PROGRESS`.

Before recovering it, verify that no replay process is still active.

Use a threshold of at least 900 seconds:

```powershell
docker compose run --rm --no-deps --entrypoint python consumer -m src.replay_dead_letter 3 --recover-stale-after-seconds 900
```

Replace `3` with the actual dead-letter ID.

Do not use stale recovery as a routine retry mechanism.

## 8. Verify Replay and Projection

Check the replay result:

```sql
SELECT
    dead_letter_id,
    replay_status,
    replay_attempts,
    replayed_at,
    replayed_topic,
    replayed_partition,
    replayed_offset,
    replay_error
FROM dead_letter_events
WHERE dead_letter_id = 2;
```

Verify the event processing ledger:

```sql
SELECT
    event_id,
    aggregate_id,
    aggregate_version,
    event_type,
    processing_status,
    processed_at
FROM processed_events
ORDER BY aggregate_version;
```

Verify the business projection:

```sql
SELECT
    flight_id,
    current_status,
    latest_event_sequence,
    projection_updated_at
FROM flight_status_projection;
```

The event ledger and projection must be consistent with the expected aggregate version.

## 9. Delivery Guarantees and Limitations

This implementation provides at-least-once delivery with database-backed idempotency.

It does not guarantee global exactly-once processing across PostgreSQL and Kafka.

A failure after Kafka publication but before updating the dead-letter record can result in duplicate publication.

The consumer's idempotency ledger protects database business effects against duplicate event delivery.

Additional operational considerations:

- Investigate poison messages rather than replaying them indefinitely.
- Preserve the original message key during replay.
- Verify the consumer projection after replay.
- Never mark a record `PUBLISHED` manually without confirming publication.
- Recover stale claims only after checking for active replay processes.
- Keep the original message and failure details for investigation.

## 10. Automated Verification

Run the unit tests:

```powershell
docker compose run --rm --no-deps --entrypoint python consumer -m unittest discover -s tests -v
```

Compile the Python modules:

```powershell
docker compose run --rm --no-deps --entrypoint python consumer -m py_compile src/consumer.py src/replay_dead_letter.py
```

The duplicate-delivery test should return `DUPLICATE` and leave the projection unchanged.
