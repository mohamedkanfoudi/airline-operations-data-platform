# Airline Operations Data Platform

An enterprise-style airline data engineering portfolio focused on operational CDC, reliable event processing, historical airline data, Microsoft Fabric analytics and production-minded engineering.

**Current status (29 December 2026):** local PostgreSQL → Debezium → Redpanda → Python consumer foundation implemented and exercised. Fabric Bronze/Silver and dbt Gold reporting marts are validated for BTS January 2026; all six committed singular dbt tests passed in the Fabric-managed job. The next milestone is CDC-to-Fabric integration. Multi-month BTS expansion follows after CDC is flowing; Power BI is postponed.

Project control, roadmap and decisions: https://github.com/mohamedkanfoudi/airline-platform-control

## Current local architecture

`PostgreSQL (operational source + outbox)`
→ `Debezium PostgreSQL connector`
→ `Redpanda (Kafka API)`
→ `Python consumer`
→ `PostgreSQL CQRS projection + processed-event ledger`

The consumer includes event decoding, aggregate-version checks, database-backed idempotency, retry tracking, dead-letter handling and controlled replay. The current delivery guarantee is at-least-once transport with idempotent database effects; this is not a claim of global exactly-once processing.

## Analytical architecture

- **Historical sources:** BTS Reporting Carrier On-Time Performance (US domestic reporting-carrier data) and OurAirports reference data.
- **Operational source:** synthetic PostgreSQL data and outbox CDC.
- **Analytical platform:** Microsoft Fabric Lakehouse / OneLake.
- **Bronze/Silver:** Fabric PySpark ingestion, standardization and quality preparation.
- **Gold:** Fabric-managed dbt job with staging views, dimensions, flight fact and airline/airport monthly reporting marts.
- **Consumption:** Power BI semantic model and airline operations dashboard (deferred until CDC integration and historical month expansion are stable).
- **Engineering:** dbt tests/docs/lineage, automated tests, CI/CD, data quality, reconciliation, security, observability and cost/performance controls.

The CDC-to-Fabric transport path will be selected only after a small compatibility spike. Local Redpanda is a development broker, not a promise of direct managed-service equivalence.

## Current analytical validation

- BTS Silver: 544,003 records for January 2026.
- Airport reference Silver: 86,602 airports.
- Flight fact: 544,003 rows with 544,003 distinct flight keys.
- Airline monthly mart: 13 carrier-month rows and 544,003 scheduled operations; 517,222 eligible arrivals; 409,747 on-time arrivals; 107,475 delayed arrivals.
- Airport monthly mart: 342 destination airport-month groups and 341 origin airport-month groups; each activity type reconciles to 544,003 operations.
- Both reporting marts have passed manual monthly-grain duplicate checks (zero duplicate groups).

These are validations for the January 2026 source slice only. The flight business key must be revalidated across multiple months before multi-month use.

## Repository structure

- `source-database/`: operational schema and migrations.
- `fabric/`: Fabric notebook source exports, Lakehouse documentation and analytical implementation assets.
- `consumer/`: CDC event consumer, dead-letter replay and tests.
- `docs/`: local setup, source validation, failure scenarios and operational runbooks.
- dbt source files: repository-root `dbt_project.yml`, `models/` (staging, dimensions, facts, marts) and six singular SQL tests under `tests/`.

**dbt source-control note:** the root-level dbt project is connected to the Fabric-managed dbt job. The committed staging, dimension, fact and mart SQL models and all six singular tests have now run successfully in Fabric (user-confirmed). GitHub is the source of truth for dbt code; edit SQL/YAML/tests in VS Code or GitHub, commit and push, then run the connected project in Fabric. Never commit the PAT or workspace credentials.

## Delivery plans

- [Fabric MVP plan](docs/FABRIC_MVP_PLAN.md): batch-first OneLake Bronze/Silver/Gold and Power BI delivery.
- [CDC-to-Fabric integration plan](fabric/docs/CDC_TO_FABRIC_PLAN.md): active bridge compatibility spike, raw landing, correctness and resume checklist.
- [dbt implementation plan](https://github.com/mohamedkanfoudi/airline-platform-control/blob/main/DBT_IMPLEMENTATION_PLAN.md): adapter decision gate, modelling standards, tests, lineage and CI/CD.
- [Source validation plan](docs/SOURCE_VALIDATION_PLAN.md): staged BTS and OurAirports inputs, profiling and ingestion contracts.

## Local development

See [docs/LOCAL_DEVELOPMENT.md](docs/LOCAL_DEVELOPMENT.md). The local stack is a development environment, not production hardening.

## Data and security

- Keep source data outside Git; use small synthetic fixtures for tests.
- Do not commit .env files, credentials, GitHub PATs, tokens or private data.
- BTS historical records represent US domestic reporting-carrier performance, not global flight tracking.
- OurAirports is reference data and requires quality checks.
- NOAA weather enrichment is optional and deferred until the core Fabric MVP is working.
- Cloud capacity/resources require a cost estimate and explicit approval.

## Next milestones

1. Start C061: validate a supported, secure and costed CDC ingress path from the existing local Redpanda stream into Fabric.
2. Implement a thin bridge and append-only raw CDC landing in OneLake; preserve event envelopes and source metadata.
3. Add idempotent canonical processing and reconcile with PostgreSQL.
4. After CDC is flowing, add BTS months through a manifest and restartable loader; validate the five-column flight key across months before changing dbt models.
5. Resume Power BI after CDC and multi-month history are stable. Broad rollback/failure-injection tests, CI/CD and hardening remain later work.
