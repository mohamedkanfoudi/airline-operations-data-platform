# Airline Operations Data Platform

An enterprise-style airline data engineering portfolio focused on operational CDC, reliable event processing, historical airline data, Microsoft Fabric analytics and production-minded engineering.

**Current status (28 December 2026):** local PostgreSQL → Debezium → Redpanda → Python consumer foundation implemented and exercised. Fabric batch analytics is complete through Bronze, Silver and dbt Gold reporting marts for BTS January 2026. dbt tests and Power BI remain.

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
- **Consumption:** Power BI semantic model and airline operations dashboard (next milestone).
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

**dbt source-control note:** a root-level dbt project baseline is now committed alongside the existing project folders—not nested under `fabric/dbt/`. It includes staging, dimension, fact and mart SQL plus six singular tests. These files were reconstructed from the validated design discussed in the project; compare them with the live Fabric job and run them before treating the GitHub copy as validated. Fabric's GitHub-connected dbt job requires `dbt_project.yml` at the repository root. Never commit the PAT or workspace credentials.

## Delivery plans

- [Fabric MVP plan](docs/FABRIC_MVP_PLAN.md): batch-first OneLake Bronze/Silver/Gold and Power BI delivery.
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

1. Connect the Fabric dbt job to the root-level GitHub dbt project.
2. Validate the committed SQL against the live Fabric project and execute the six singular tests for monthly grain, KPI consistency and reconciliation.
3. Publish the Power BI semantic model and dashboard.
4. Validate the CDC-to-Fabric bridge and its cost before adding operational events to Fabric.
5. Continue local command-path, projection-rebuild, integration-test and CI/CD hardening.
