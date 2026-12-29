# Project State

**As of:** 2026-12-29  
**Status:** Local CDC source/consumer foundation exercised; Fabric Bronze/Silver and dbt Gold validated for BTS January 2026; next active milestone is CDC-to-Fabric integration. Power BI and multi-month BTS expansion are deferred until CDC is flowing.  
**Control repository:** https://github.com/mohamedkanfoudi/airline-platform-control

## Repositories
- Control repository owns project intent, architecture, decisions, roadmap, commit plan and session history.
- This implementation repository owns executable code, SQL/migrations, dbt models/tests, Fabric notebook exports and implementation runbooks.
- Keep both repositories synchronized after material progress or priority changes.

## Implemented local CDC foundation
- Docker Compose baseline: PostgreSQL 16, Redpanda Kafka API, Debezium Connect 2.7 and Python consumer.
- Operational schema/migrations cover flights, flight_events, outbox_events, flight_status_projection, processed-event idempotency and dead-letter/replay tracking.
- Debezium PostgreSQL outbox connector configured and exercised locally.
- Python consumer decodes Debezium envelopes, validates aggregate versions, applies projection changes with a PostgreSQL idempotency ledger and commits Kafka offsets after database processing.
- Persistent failure tracking, bounded retry, dead-letter storage, replay utility, stale replay-claim recovery and operational runbook are present.
- Seven consumer unit tests passed; Python compilation succeeded.
- Latest verified local CDC implementation milestone recorded in control history: `f73bb66d6f55f33e93bc2088145a8d1f966529da`.

### Local validation evidence
- PostgreSQL logical WAL enabled and Docker Compose services became healthy.
- Outbox events reached local Redpanda through Debezium.
- FlightCreated v1 and FlightStatusChanged lifecycle events were applied to the CQRS projection.
- Duplicate delivery returned DUPLICATE without changing the projection.
- A version-gap event caused transaction rollback.
- Poison message reached five persisted attempts and was dead-lettered.
- Valid replay was published and applied; already-published replay was refused.
- Stale replay claim recovery was exercised.

These validations cover the local paths only. They do not prove cloud integration, connector outage recovery, a complete transactional business command API or deterministic full projection rebuild.

## Fabric baseline — January 2026 only
- Workspace: `My workspace`; Lakehouse: `airline_lakehouse`. No F2 capacity, Warehouse or additional paid resource has been approved.
- Notebook source exports: `fabric/notebooks/nb_01_bronze_ingestion.ipynb` and `nb_02_silver_quality.ipynb`.
- Bronze/Silver initial slice includes BTS January 2026 and five OurAirports datasets. Counts: BTS 544,003; airports 86,602; frequencies 30,427; countries 249; regions 3,989; runways 49,959; total 715,229.
- Unmatched PBI airport references were retained and flagged (3,108 origin and 3,109 destination occurrences).
- Root-level dbt project is connected to the Fabric-managed dbt job through GitHub.
- Staging models: `stg_bts_ontime`, `stg_airports`.
- Dimensions: `dim_date` (31), `dim_carrier` (14), `dim_airport` (86,603).
- Fact: `fact_flight_performance` (544,003 rows; 544,003 distinct candidate keys for January 2026).
- Marts: `mart_airline_monthly_performance`, `mart_airport_monthly_performance`.
- **User confirmed all committed dbt models and all six singular tests passed in Fabric.** Tests cover both mart-grain uniqueness checks, both KPI consistency checks and both fact reconciliation checks.
- The five-column candidate key `flight_date + carrier + flight_number + origin + destination` is proven unique only for January 2026. Multi-month uniqueness and incremental behavior remain unproven.

## Current priority
1. CDC-to-Fabric compatibility spike (C061): inspect the actual tenant-supported ingress options; prove connectivity, authentication, event schema, key/ordering semantics, checkpoint/replay and cost.
2. Implement a thin bridge and append-only raw CDC landing in OneLake, preserving the original event envelope and source metadata.
3. Build idempotent canonical processing and reconcile Fabric records against PostgreSQL.
4. After CDC is flowing, implement BTS monthly manifest and restartable loader (C026–C027), then add more months and validate the candidate key across the expanded history.
5. Resume Power BI after CDC and historical expansion are stable.

See `fabric/docs/CDC_TO_FABRIC_PLAN.md` for the detailed integration plan.

## Not yet implemented or verified
- CDC-to-Fabric transport/bridge and OneLake raw event landing.
- Fabric-side CDC canonicalization, replay/idempotency and PostgreSQL reconciliation.
- C034/C035 full completion criteria: immutable versioning/checksum/rerun controls, complete quarantine and automated contract gates.
- BTS monthly manifest/loader and multi-month key validation.
- Complete transactional business command path and deterministic CQRS projection rebuild.
- Reproducible Debezium connector registration/configuration committed to Git and dedicated connector outage/restart validation.
- Power BI semantic model/report (deferred).
- dbt CI/environment promotion, broader integration tests, security, SLOs, performance and DR.

## Deferred
- Power BI is postponed, not cancelled.
- Rollback/atomicity failure-injection tests and broad hardening are postponed. Essential event-contract, idempotency and reconciliation checks for the CDC integration are not optional.
- NOAA remains optional and deferred.
- No paid Fabric capacity, Eventstream/Eventhouse or Azure bridge resource may be provisioned without an explicit cost estimate and user approval.
- Synthetic operational CDC data must remain clearly distinguished from historical BTS data.
- Do not claim global exactly-once across PostgreSQL, broker and Fabric.

## Resume checkpoint
1. Read the control repository `PROJECT_STATE.md`, `ROADMAP.md`, `COMMIT_PLAN.md`, `ARCHITECTURE.md` and `CDC_FABRIC_INTEGRATION.md`.
2. Inspect current implementation code/configuration, not only documentation: Docker Compose, migrations, Debezium connector setup evidence, consumer and Fabric notebook sources.
3. Start with C061 compatibility validation. Do not start Power BI or BTS month expansion first.
4. Confirm tenant capabilities and cost before provisioning.
5. Update both repositories with verified evidence after meaningful progress.
