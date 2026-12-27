# Fabric MVP — Batch-First Analytical Vertical Slice

**Target:** Microsoft Fabric Lakehouse on OneLake.  
**Status:** planned; no Fabric workspace, capacity or cloud resources are provisioned by this document.  
**Control plan:** see the control repository ROADMAP.md and COMMIT_PLAN.md.

## Objective

Deliver a real analytical product in Fabric early. Use the staged BTS January 2026 file and OurAirports reference snapshots to build Bronze, Silver and Gold, then publish a Power BI semantic model. Do not wait for every advanced local Kafka failure scenario.

## Scope

### Inputs
- BTS Reporting Carrier On-Time Performance, January 2026.
- OurAirports airports, runways, countries, regions and airport frequencies.
- Synthetic PostgreSQL operational events are a later, separate data product; never represent them as real BTS flight activity.
- NOAA weather is deferred.

### Bronze — immutable source landing
For each file, preserve the source payload and attach metadata:
- source_system, source_file, source_retrieved_at;
- ingestion_run_id, ingestion_timestamp;
- file_checksum, schema_version;
- source_row_number where practical.

Requirements:
- no silent overwrite of a previous source version;
- reruns are identifiable and controlled;
- record source file and row counts;
- keep raw files outside Git.

### Silver — validated canonical data
BTS:
- explicit schema and types;
- normalized carrier and airport codes;
- parsed service date and time fields;
- explicit cancellation/diversion handling;
- duplicate detection based on profiled candidate key, not guessed key;
- invalid rows quarantined with reason codes.

OurAirports:
- typed airport/runway/reference entities;
- preserve source IDs and original codes;
- validate coordinates, key uniqueness and foreign-key coverage;
- keep unknown/unmatched airport references observable.

### Gold — analytical product
Start with a documented grain: one row per BTS reported flight record, subject to source-key profiling.

Build:
- flight performance fact;
- airport dimension with stable source ID and code attributes;
- carrier dimension if the source fields support it cleanly;
- date dimension only if it adds clear value.

Define measures precisely:
- scheduled flights;
- completed flights;
- cancelled flights and cancellation rate;
- diverted flights;
- average arrival delay for the explicitly defined eligible population;
- on-time arrival rate using a documented threshold and denominator;
- delay minutes by cause, with null/eligibility semantics documented.

Do not mix cancelled/diverted flights into average-delay denominators without an explicit business rule.

### Power BI
Publish a semantic model over Gold:
- explicit relationships and date behavior;
- measures defined once in the semantic layer;
- report pages for overview, carrier performance, airport performance and delay causes;
- clearly label the data as US domestic BTS reporting data and the covered period.

## Acceptance criteria

1. Source profile records exact headers, row counts, checksums, date coverage, nulls, duplicates and key candidates.
2. Bronze preserves source inputs and ingestion metadata.
3. Silver has explicit schemas, validation rules and quarantine outputs.
4. Gold has documented grain, keys, relationships and metric definitions.
5. Rerunning the same source file does not create duplicate logical records.
6. Reconciliation compares source, Bronze, Silver, quarantine and Gold counts.
7. Power BI measures reconcile to SQL checks on the Gold tables.
8. No raw data or credentials are committed to Git.
9. Capacity/resource cost is estimated before any paid cloud resource is started.

## Delivery sequence

1. Profile local BTS and OurAirports files.
2. Record accepted schemas and key strategy.
3. Create the Fabric workspace/Lakehouse only after checking tenant availability and cost.
4. Land Bronze files.
5. Build Silver transformations and quarantine.
6. Build Gold fact/dimensions and reconciliation.
7. Publish semantic model and dashboard.
8. Add CDC-to-Fabric only after a separate compatibility test.

## Explicit non-goals for the first slice

- Global live flight tracking.
- Weather enrichment.
- Direct Redpanda-to-Fabric connectivity assumption.
- Full multi-tenant security framework.
- Full CI/CD and Terraform automation.
- Exactly-once claims across systems.
