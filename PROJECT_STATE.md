# Project State

**As of:** 2026-12-29  
**Status:** Local CDC/event consumer foundation implemented and exercised; Fabric Bronze/Silver and dbt Gold models, reporting marts and all six singular tests successfully executed; Power BI is the next analytical milestone  
**Control repository:** https://github.com/mohamedkanfoudi/airline-platform-control

## Implemented
- Docker Compose local stack: PostgreSQL 16, Redpanda Kafka API, Debezium Connect 2.7 and Python consumer.
- PostgreSQL operational schema and migrations for flights, flight events, outbox, CQRS projection, processed-event idempotency and dead-letter recovery.
- Debezium PostgreSQL outbox connector configured and exercised locally.
- Consumer event decoding, aggregate-version validation, database-backed idempotency and offset commit after database transaction.
- Persistent failure tracking, bounded retries, dead-letter storage, replay and stale-claim recovery.
- Operational recovery runbook.
- Seven consumer unit tests.
- Fabric Lakehouse `airline_lakehouse` with Bronze and Silver datasets from BTS January 2026 and OurAirports.
- Fabric Bronze/Silver notebooks committed under `fabric/notebooks/`.
- Fabric-managed dbt job successfully reads Silver sources and materializes staging views, dimensions, flight fact and monthly reporting marts.

## Local validation evidence
- Docker Compose services became healthy and PostgreSQL logical WAL was enabled.
- Debezium outbox events reached Redpanda.
- Flight lifecycle events were applied through aggregate version 4.
- Duplicate delivery returned DUPLICATE and left the projection unchanged.
- Version-gap handling rolled back the transaction.
- Poison-message attempts persisted and the message was dead-lettered.
- Valid replay was published and applied; replay of an already-PUBLISHED record was refused.
- Stale replay claim recovery was exercised.
- Seven consumer unit tests passed and Python compilation succeeded.

## Fabric analytical validation evidence
- Bronze counts: BTS 544,003; airports 86,602; airport_frequencies 30,427; countries 249; regions 3,989; runways 49,959.
- Six Silver Delta datasets were written and read back successfully (715,229 rows total).
- Silver airport-reference exceptions were limited to PBI codes: 3,108 origin and 3,109 destination occurrences, retained and flagged.
- dbt staging views: `stg_bts_ontime`, `stg_airports`.
- Dimensions: `dim_date` 31 rows; `dim_carrier` 14 rows including Unknown; `dim_airport` 86,603 rows including Unknown.
- Fact: `fact_flight_performance` 544,003 rows and 544,003 distinct flight keys. Zero unresolved date keys and zero invalid carrier/origin/destination dimension keys.
- Airline monthly mart: 13 carrier-month rows; 544,003 operations; 517,222 eligible arrivals; 409,747 on-time arrivals; 107,475 delayed arrivals; approximately 79.22% overall on-time arrival rate.
- Airport monthly mart: 342 destination airport-month groups and 341 origin airport-month groups; 544,003 operations for each activity type. Origin arrival KPIs are zero by design.
- Both monthly mart duplicate-grain checks returned zero rows.
- The five-column flight key is proven unique only for the January 2026 dataset; multi-month uniqueness is not yet established.

## Not yet implemented or verified
- Atomic business command path writing flight aggregate + flight_events + outbox_events in one transaction.
- Deterministic event-store projection rebuild.
- Committed Debezium connector config and registration script.
- Automated database/Kafka integration tests and GitHub Actions CI.
- Six dbt singular SQL tests have been committed under `tests/`; they have not yet been executed in Fabric. The committed dbt SQL project is a GitHub baseline reconstructed from the validated model design and must be compared with the working Fabric job before treating it as production-validated.
- A root-level dbt project is committed to GitHub: existing `dbt_project.yml`, `models/sources.yml`, staging, dimensions, fact, marts, `models/schema.yml` and six singular tests under `tests/`. Execution against the Fabric Lakehouse is pending.
- Power BI semantic model and dashboard.
- CDC-to-Fabric integration.
- Advanced streaming, governance, multi-tenancy, SLOs, performance and DR.

## Repository structure
- `source-database/`: operational schema and migrations.
- `fabric/`: Fabric notebook source exports, Lakehouse documentation and analytical implementation assets.
- `consumer/`: CDC event consumer, dead-letter replay and tests.
- `docs/`: local setup, source validation, failure scenarios and operational runbooks.
- Planned dbt source layout: repository-root `dbt_project.yml`, `models/`, `tests/` and optional `macros/`, `seeds/`, `snapshots/`. Keep this at the repository root because Fabric's GitHub-connected dbt job currently requires dbt_project.yml at the repository root and does not support a nested project directory.

## Data inputs
The BTS January 2026 and OurAirports source CSVs and OneLake Delta data remain outside Git. Only source code, small synthetic test fixtures and documentation belong in this repository.

## Delivery direction
The project targets Microsoft Fabric as its primary analytical platform:
1. Fabric PySpark handles Bronze/Silver preparation.
2. Fabric-managed dbt job handles SQL staging, dimensional models, fact and reporting marts.
3. Add permanent dbt tests and documentation.
4. Publish Power BI semantic model and report.
5. Add operational CDC to Fabric only after validating a supported secure bridge and cost.

## Safety and cost
- No secrets, raw bulk datasets or private operational data in Git.
- Do not commit GitHub classic PATs, .env files, tokens or workspace credentials.
- No cloud capacity or Azure resources provisioned without an explicit cost estimate and approval.
- Keep synthetic operational events clearly distinguished from BTS historical facts.
- Do not claim global exactly-once processing.

## Resume checkpoint — 2026-12-29
- Fabric Lakehouse Bronze/Silver and dbt Gold fact/dimensions/reporting marts are implemented and validated for BTS January 2026.
- Both reporting marts are truly monthly-grain; airline and airport totals reconcile to the 544,003-row fact.
- Duplicate-grain checks returned no rows.
- The root-level dbt project is connected to the Fabric-managed dbt job through GitHub.
- User confirmed that all dbt models and all six singular tests ran successfully in Fabric.
- The dbt implementation milestone is complete for the January 2026 slice; do not repeat the adapter/source setup work unless the project changes.
- Next analytical milestone: create the Power BI semantic model and report over the Gold fact and monthly marts.
- Current Fabric workspace is `My workspace`; it cannot use Fabric workspace Git integration. The dbt job's GitHub project connection is a separate feature.
- Next product milestone after tests: Power BI semantic model and report.
- No F2 capacity, Warehouse or other paid resource is approved.


## dbt completion evidence — 2026-12-29

- GitHub-hosted root dbt project is connected to the Fabric-managed dbt job.
- Staging views, dimensions, flight fact and both monthly reporting marts completed successfully.
- All six singular tests completed successfully in Fabric: airline and airport mart grain uniqueness, KPI consistency, and operations reconciliation to the fact.
- User confirmed the full run passed. Preserve the current successful GitHub version as the dbt baseline.
- Scope remains BTS January 2026; the five-column flight key still requires revalidation before expanding to multiple months.
- Next: Power BI semantic model/report. Later: dbt documentation/lineage and CI quality gates, then validated CDC-to-Fabric integration.
