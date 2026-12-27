# Project State

**As of:** 2026-12-27  
**Status:** Local CDC/event consumer foundation implemented and exercised; Fabric analytical MVP not started  
**Control repository:** https://github.com/mohamedkanfoudi/airline-platform-control

## Implemented
- Docker Compose local stack: PostgreSQL 16, Redpanda Kafka API, Debezium Connect 2.7 and Python consumer.
- PostgreSQL operational schema and migrations for flights, flight events, outbox, CQRS projection, processed-event idempotency and dead-letter recovery.
- Debezium PostgreSQL outbox connector configured and exercised locally.
- Consumer event decoding, aggregate-version validation, database-backed idempotency and offset commit after database transaction.
- Persistent failure tracking, bounded retries, dead-letter storage, replay and stale-claim recovery.
- Operational recovery runbook.
- Seven consumer unit tests.

## Local validation evidence
- Docker Compose services became healthy and PostgreSQL logical WAL was enabled.
- Debezium outbox events reached Redpanda.
- Flight lifecycle events were applied through aggregate version 4.
- Duplicate delivery returned DUPLICATE and left the projection unchanged.
- Version-gap handling rolled back the transaction.
- Poison-message attempts persisted and the message was dead-lettered.
- Valid replay was published and applied; replay of an already-PUBLISHED record was refused.
- Stale replay claim recovery was exercised.
- Seven unit tests passed and Python compilation succeeded.

Latest verified implementation milestone: `f73bb66d6f55f33e93bc2088145a8d1f966529da`.

## Not yet implemented
- Atomic business command path writing flight aggregate + flight_events + outbox_events in one transaction.
- Deterministic event-store projection rebuild.
- Committed Debezium connector config and registration script.
- Automated database/Kafka integration tests and CI workflow.
- Restartable BTS and OurAirports ingestion.
- Microsoft Fabric Lakehouse / OneLake Bronze, Silver and Gold.
- Power BI semantic model and dashboard.
- CDC-to-Fabric integration.
- Advanced streaming, governance, multi-tenancy, SLOs, performance and DR.

## Data inputs
A local data folder outside Git contains OurAirports reference CSVs and a BTS January 2026 on-time CSV. Source profiling and ingestion contracts remain to be completed.

## Delivery direction
The project targets Microsoft Fabric as its primary analytical platform. Move to a batch-first Fabric vertical slice as soon as the minimum local operational foundation is stable; do not wait for every advanced Kafka/streaming failure scenario.

The first Fabric slice is:
1. Land the BTS month and OurAirports snapshots into OneLake Bronze.
2. Transform and validate them with Fabric PySpark/SQL into Silver.
3. Run a dbt adapter/runtime compatibility spike; select one supported writable Fabric target and document cost/authentication evidence.
4. Build tested, documented dbt Gold flight-performance models with explicit grain and measures.
5. Publish a Power BI semantic model and a concise dashboard.
6. Add the operational CDC feed to Fabric only after validating the supported bridge and its cost.

## Safety and cost
- No secrets, raw bulk datasets or private operational data in Git.
- No cloud capacity or Azure resources provisioned without an explicit cost estimate and approval.
- Keep synthetic operational events clearly distinguished from BTS historical facts.
- Do not claim global exactly-once processing.
