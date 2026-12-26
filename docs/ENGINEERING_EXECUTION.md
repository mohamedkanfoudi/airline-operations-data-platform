# Engineering Execution Model

This repository is an executable engineering portfolio, not a happy-path demo.

## Required lifecycle for every major capability
1. Define business scenario and system invariant.
2. Implement the smallest useful capability.
3. Add observability and correlation identifiers.
4. Inject a realistic failure.
5. Capture logs, metrics and affected records.
6. Diagnose using evidence.
7. Recover using a documented procedure.
8. Reconcile source and target state.
9. Add automated regression coverage.
10. Record trade-offs and remaining limitations.

## Failure domains
- CDC: duplicate delivery, out-of-order updates, connector outage/restart, deletes/tombstones, source log retention.
- Outbox/events: transaction atomicity, publisher outage, replay, projection rebuild.
- Streaming: late events, watermark boundaries, checkpoint recovery, skew, backpressure and state growth.
- Backfill: interruption, idempotent resume, concurrent CDC, snapshot high-watermark and reconciliation.
- Schema: additive evolution, breaking changes, incompatible consumers and contract enforcement.
- Data quality: missing partitions, malformed rows, duplicates, invalid references and silent partial success.
- Security: tenant isolation, least privilege, secret leakage, retention and audit.
- Operations: SLO breach, monitoring outage, deployment rollback, concurrency, cost regression and disaster recovery.

## Evidence format
Each scenario should have a markdown record under docs/failure-scenarios/ containing:
- ID, owner, status and affected components
- invariant and expected behavior
- preconditions and injection steps
- observable signals
- blast radius
- diagnosis
- recovery
- source-to-target correctness proof
- automated test and captured output
- lessons and limitations

A scenario is VERIFIED only when a repeatable test and correctness evidence exist.

## Commit conventions
Use sequential planning IDs from the control repository, e.g. C004. Prefix messages with FEAT, TEST, FIX, DOCS, INFRA or PERF. Split commits when reviewability benefits. Do not mark a commit complete without acceptance evidence.

## Local-first and cost
Docker/local services are the default. Do not provision cloud resources or incur costs without an explicit cost estimate and user approval. Keep bulk source data outside Git.
