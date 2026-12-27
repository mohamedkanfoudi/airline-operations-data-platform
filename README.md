# Airline Operations Data Platform

An enterprise-style airline data engineering portfolio focused on operational CDC, reliable event processing, historical airline data, Microsoft Fabric analytics and production-minded engineering.

**Current status (27 December 2026):** local PostgreSQL → Debezium → Redpanda → Python consumer flow implemented and exercised. The first Microsoft Fabric batch slice is also complete through Bronze and Silver; Gold/dbt/Power BI remain.

Project control, roadmap and decisions: https://github.com/mohamedkanfoudi/airline-platform-control

## Current local architecture

`PostgreSQL (operational source + outbox)`
→ `Debezium PostgreSQL connector`
→ `Redpanda (Kafka API)`
→ `Python consumer`
→ `PostgreSQL CQRS projection + processed-event ledger`

The consumer includes event decoding, aggregate-version checks, database-backed idempotency, retry tracking, dead-letter handling and controlled replay. The current delivery guarantee is at-least-once transport with idempotent database effects; this is not a claim of global exactly-once processing.

## Target analytical architecture

- **Historical sources:** BTS Reporting Carrier On-Time Performance (US domestic reporting-carrier data) and OurAirports reference data.
- **Operational source:** synthetic PostgreSQL data and outbox CDC.
- **Analytical platform:** Microsoft Fabric Lakehouse / OneLake.
- **Processing:** Fabric ingestion/PySpark for Bronze and Silver preparation; dbt for tested, documented SQL staging and Gold models after adapter validation.
- **Consumption:** Power BI semantic model and airline operations dashboard.
- **Engineering:** automated tests, CI/CD, dbt lineage/docs, data quality, reconciliation, security, observability and cost/performance controls.

The CDC-to-Fabric transport path will be selected only after a small compatibility spike. Local Redpanda is a development broker, not a promise of direct managed-service equivalence.

## Repository structure

- `source-database/`: operational schema and migrations.
- `fabric/`: Fabric notebook source exports, Lakehouse documentation and analytical implementation assets.
- `consumer/`: CDC event consumer, dead-letter replay and tests.
- `docs/`: local setup, source validation, failure scenarios and operational runbooks.
- `docker-compose.yml`: local PostgreSQL, Redpanda, Debezium Connect and consumer stack.

## Delivery plans

- [Fabric MVP plan](docs/FABRIC_MVP_PLAN.md): batch-first OneLake Bronze/Silver/Gold and Power BI delivery.
- [dbt implementation plan](https://github.com/mohamedkanfoudi/airline-platform-control/blob/main/DBT_IMPLEMENTATION_PLAN.md): adapter decision gate, modelling standards, tests, lineage and CI/CD.
- [Source validation plan](docs/SOURCE_VALIDATION_PLAN.md): staged BTS and OurAirports inputs, profiling and ingestion contracts.

## Local development

See [docs/LOCAL_DEVELOPMENT.md](docs/LOCAL_DEVELOPMENT.md). The local stack is a development environment, not production hardening.

## Data and security

- Keep source data outside Git; use small synthetic fixtures for tests.
- Do not commit `.env`, credentials, tokens or private data.
- BTS historical records represent US domestic reporting-carrier performance, not global flight tracking.
- OurAirports is reference data and requires quality checks.
- NOAA weather enrichment is optional and deferred until the core Fabric MVP is working.
- Cloud capacity/resources require a cost estimate and explicit approval.

## Project status

The operational event foundation is partially complete. The first Fabric batch vertical slice has completed Bronze and Silver for BTS January 2026 and OurAirports (715,229 Silver rows verified). The next analytical milestone is the Gold dimensional model, preceded by explicit grain/key/metric definitions and a dbt compatibility spike. The operational transactional command path and projection rebuild remain open.
