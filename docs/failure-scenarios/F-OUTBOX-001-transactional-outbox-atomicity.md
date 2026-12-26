# F-OUTBOX-001 — Transactional Outbox Atomicity

**Status:** PLANNED. Target work: C010–C011.

## Invariant
A committed business state transition and its corresponding outbox event are committed in the same PostgreSQL transaction. No committed business update may lack its event, and no event may describe a rolled-back update.

## Failure injections
1. Application fails before transaction begins.
2. Application fails after aggregate update but before outbox insert.
3. Application fails after outbox insert but before COMMIT.
4. Connection drops during COMMIT and the client cannot know whether it committed.

## Expected behavior
Cases 1–3 leave either no change or a complete aggregate+outbox pair. Case 4 is resolved by querying durable state using a stable command/idempotency identifier, not blindly retrying a non-idempotent command.

## Proof
Integration tests inspect aggregate version and outbox event ID after each injected failure. Reconciliation asserts that every committed transition has exactly one corresponding outbox record.

## Recovery and lesson
Document transaction boundaries, retry behavior and client uncertainty after connection loss. The outbox does not guarantee exactly-once delivery; consumers must remain idempotent.
