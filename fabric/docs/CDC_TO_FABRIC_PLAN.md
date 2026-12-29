# CDC-to-Fabric Integration Plan

**Status:** Active next milestone; bridge not yet selected or implemented.  
**Last updated:** 2026-12-29  
**Control plan:** https://github.com/mohamedkanfoudi/airline-platform-control/blob/main/CDC_FABRIC_INTEGRATION.md

## Objective

Deliver a thin, reliable path for synthetic operational flight events from the existing PostgreSQL/Debezium/Redpanda stack into Microsoft Fabric. First prove a supported ingress and land raw events in OneLake. Preserve event identity, aggregate version, source metadata and the original envelope so downstream processing can be replayed and reconciled.

This operational stream is separate from historical BTS US domestic flight-performance data.

## Existing local source path

`PostgreSQL 16 outbox_events` → `Debezium Connect 2.7` → `Redpanda Kafka API` → `Python consumer`

The local consumer currently handles Debezium envelope decoding, aggregate-version checks, database-backed idempotency, projection updates, offset commit after database processing, bounded retry, dead-letter handling and replay. It is a local consumer, not a Fabric bridge.

## Existing outbox contract and local topology

The committed outbox table in `source-database/migrations/001_operational_core.sql` contains `event_id`, `aggregate_type`, `aggregate_id`, `aggregate_version`, `event_type`, `schema_version`, `payload` and `created_at` (plus `published_at`). The local consumer subscribes by default to `airline.public.outbox_events` and currently applies `FlightCreated` and `FlightStatusChanged`; unsupported event types are recorded as ignored by the local projection consumer. The Fabric raw landing should preserve all event types and their raw envelopes, not inherit the local consumer's supported-event filter.

Docker Compose exposes Redpanda externally on `localhost:19092` and internally to containers on `redpanda:9092`. Debezium Connect exposes its REST API on `localhost:8083`. These are local development endpoints, not public cloud endpoints. The Debezium connector has been configured/exercised locally, but a reproducible connector registration/configuration artifact is not currently present in the tracked repository tree.

## C061 — compatibility spike (next task)

Do not assume Fabric can reach a developer's localhost Redpanda broker or that direct Redpanda-to-Eventstream connectivity is supported in the user's tenant.

Inspect and compare tenant-supported options, potentially:
- A Fabric-supported Kafka-compatible source/connector.
- A managed broker/relay such as Azure Event Hubs, if available and cost-acceptable.
- A controlled relay process that consumes Redpanda and publishes to a supported Fabric ingress/API.
- A micro-batch file/OneLake landing fallback if streaming ingress is unavailable or unaffordable.

For each option validate:
1. Tenant feature availability and network reachability.
2. Authentication/identity and secret handling.
3. Event envelope/schema preservation.
4. Partition/key behavior and per-aggregate ordering.
5. Checkpointing, duplicate delivery, restart and replay.
6. Throughput/latency limits and operational complexity.
7. Cost estimate, including capacity and any always-on bridge compute.

**Acceptance:** a written architecture decision plus a minimal connectivity proof through a supported tenant path, or a clear blocker and selected fallback. Do not provision paid capacity/resources without explicit approval.

## First candidate to validate (not yet selected)

The most promising low-friction candidate is a **push relay**:

`Redpanda (local Docker)` → `small relay container on the same Docker network` → `Fabric Eventstream custom endpoint using Kafka protocol` → `Eventhouse/KQL database` → `OneLake availability` → `Lakehouse/Notebook analysis`.

Why this candidate is first:
- Fabric Eventstream supports a custom endpoint source that accepts producers using the Apache Kafka protocol. The documented Kafka connection uses SASL_SSL/PLAIN; credentials must be kept outside Git.
- The alternative Eventstream Apache Kafka source connector pulls from an existing broker, but requires the broker to be publicly accessible or connected through streaming virtual-network injection. The current Redpanda broker is local Docker on localhost, so it is not directly reachable by that connector.
- Do not assume Eventstream → Lakehouse is the right raw CDC landing. Microsoft's Lakehouse destination documentation warns that schema changes can cause columns or entire records to be lost and says Lakehouse is not recommended for streaming database CDC. Prefer validating Eventhouse for the raw semi-structured stream, then enable OneLake availability if supported.
- Eventhouse OneLake availability exposes KQL data in Delta format for Fabric notebooks/Lakehouse and near-real-time access. Its OneLake copy follows the KQL retention policy; no extra storage charge is documented for enabling OneLake availability, but Fabric capacity consumption still applies.

Official references:
- [Eventstream custom endpoint source](https://learn.microsoft.com/en-us/fabric/real-time-intelligence/event-streams/add-source-custom-app)
- [Eventstream Kafka source prerequisites](https://learn.microsoft.com/en-us/fabric/real-time-intelligence/event-streams/add-source-apache-kafka)
- [Eventstream Lakehouse destination schema warning](https://learn.microsoft.com/en-us/fabric/real-time-intelligence/event-streams/add-destination-lakehouse)
- [Eventhouse OneLake availability](https://learn.microsoft.com/en-us/fabric/real-time-intelligence/event-house-onelake-availability)
- [Eventstream delivery and retention limits](https://learn.microsoft.com/en-us/fabric/real-time-intelligence/event-streams/overview)

This is a research-backed candidate, not a decision. Confirm Eventstream/Eventhouse availability and trial/capacity behavior in the user's actual workspace before building it.

## Target logical flow

`PostgreSQL outbox` → `Debezium` → `Redpanda` → `selected secure bridge` → `Fabric raw landing` → `canonical operational events` → `reconciliation / analytical model`

Transport remains undecided until C061 passes.

## Raw event contract

Preserve the original Debezium envelope and retain, where available:
- event_id, aggregate_type, aggregate_id, aggregate_version, event_type and payload;
- source topic, partition and offset;
- Debezium operation/source metadata and source commit timestamp;
- Fabric ingestion timestamp and ingestion/run identifier;
- schema/contract version and raw payload.

Keep event time, source commit time, broker time and Fabric ingestion time distinct. Retain unknown event types in raw landing rather than silently discarding them.

## Correctness requirements

- Deduplicate by stable event_id.
- Validate per-aggregate ordering with aggregate_version, not timestamps alone.
- Design downstream effects to be idempotent under at-least-once delivery.
- Define tombstone/delete and schema evolution behavior.
- Reconcile a bounded source window against PostgreSQL using event IDs, counts and latest aggregate versions.
- Keep synthetic operational events clearly separated from BTS facts.
- Do not claim global exactly-once across PostgreSQL, Redpanda and Fabric.

## Delivery phases

1. C061: compatibility and cost spike.
2. C062: implement selected bridge/configuration with credentials externalized.
3. C063: append-only raw CDC landing in OneLake with source metadata.
4. C064: canonical Bronze/Silver processing, unknown/malformed event handling and idempotent restart.
5. C065: replay/duplicate/order checks and PostgreSQL-to-Fabric reconciliation.
6. C066: event-history/current-state analytical model with explicit grains.

The complete transactional business command path and deterministic projection rebuild remain outstanding local engineering work, but are not automatic blockers to the bridge spike. Inspect the actual outbox payload and connector behavior first. Add only the minimum prerequisite needed for a meaningful source event.

## After CDC is flowing: expand BTS history

- C026: monthly download manifest and immutable landing.
- C027: restartable/idempotent monthly loader.
- Add additional months as inserts/partitions; do not overwrite previous raw source versions.
- Revalidate `flight_date + carrier + flight_number + origin + destination` across all included months.
- Update Silver/dbt incremental models only after uniqueness, grain and reconciliation are proven.
- Reconcile counts and key metrics by month.

Power BI is postponed until CDC integration and multi-month history are stable.

## Current Fabric baseline

- Workspace: `My workspace`; Lakehouse: `airline_lakehouse`.
- Bronze/Silver: BTS January 2026 plus five OurAirports datasets, 715,229 rows total.
- dbt staging, dimensions, flight fact and two monthly marts successfully executed.
- All six singular dbt tests passed in Fabric (user-confirmed).
- January fact: 544,003 rows; candidate key unique for January only.
- No F2 capacity, Eventstream/Eventhouse or other paid resource is approved.

## Resume checklist

Inspect the latest implementation files and commit history before coding:
- `docker-compose.yml`
- `source-database/migrations/001_operational_core.sql` through `005_dead_letter_claim_recovery.sql`
- `consumer/src/consumer.py`, `consumer/src/replay_dead_letter.py`
- Debezium connector registration/configuration evidence (currently not version-controlled as a reproducible setup artifact)
- `fabric/notebooks/nb_01_bronze_ingestion.ipynb`, `nb_02_silver_quality.ipynb`
- `fabric/docs/DBT_GOLD_CHECKPOINT.md`

Start with C061; do not start Power BI or multi-month BTS loading first.
