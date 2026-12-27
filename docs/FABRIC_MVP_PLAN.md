# Fabric MVP — Batch-First Analytical Vertical Slice

**Target:** Microsoft Fabric Lakehouse on OneLake.  
**Status:** Bronze and Silver initial batch slice implemented in the user's 60-day Fabric trial workspace; Gold/dbt/Power BI remain. This status records user-reported execution, not a reproducible deployment from a clean checkout.  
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

### Gold — dbt analytical models
Use dbt for SQL-based analytical modelling after the adapter/runtime compatibility gate in the control repository DBT_IMPLEMENTATION_PLAN.md. Fabric PySpark remains responsible for distributed preparation and source-specific processing; avoid implementing the same business logic twice.

The dbt layer should include source declarations, staging/intermediate models, documented facts/dimensions, generic tests, business-rule tests and generated lineage/documentation. The exact adapter and writable Fabric target are not assumed; prove authentication, model creation, incremental behavior, tests and cost in the active tenant before selecting one. Do not assume the Lakehouse SQL analytics endpoint is writable.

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
4. dbt Gold has documented grain, keys, relationships, descriptions, lineage and metric definitions; critical tests pass and seeded defects fail.
5. Rerunning the same source file does not create duplicate logical records.
6. Reconciliation compares source, Bronze, Silver, quarantine and Gold counts.
7. Power BI measures reconcile to independent SQL checks on the Gold tables.
8. dbt project compiles from a clean checkout and produces test/manifest artifacts in CI.
9. No raw data or credentials are committed to Git.
10. Capacity/resource cost is estimated before any paid cloud resource is started.

## Delivery sequence

1. Profile local BTS and OurAirports files.
2. Record accepted schemas and key strategy.
3. [COMPLETED] Create the `airline_lakehouse` in the existing 60-day Fabric trial workspace; no additional capacity was created.
4. [COMPLETED for the initial six-dataset slice] Land Bronze files.
5. [COMPLETED for the initial six-dataset slice] Build Silver transformations, DQ flags and airport-reference exception handling. Full quarantine/restartability requirements remain open.
6. Run the dbt adapter/runtime compatibility spike and record the selected target.
7. Build dbt Gold fact/dimensions, tests and reconciliation.
8. Publish semantic model and dashboard.
9. Add dbt CI and environment-aware deployment.
10. Add CDC-to-Fabric only after a separate compatibility test.

## Explicit non-goals for the first slice

- Global live flight tracking.
- Weather enrichment.
- Direct Redpanda-to-Fabric connectivity assumption.
- Full multi-tenant security framework.
- Full CI/CD and Terraform automation.
- Exactly-once claims across systems.


## Actual execution evidence — 2026-12-27

| Dataset | Bronze rows | Silver rows |
|---|---:|---:|
| BTS on-time January 2026 | 544,003 | 544,003 |
| Airports | 86,602 | 86,602 |
| Airport frequencies | 30,427 | 30,427 |
| Countries | 249 | 249 |
| Regions | 3,989 | 3,989 |
| Runways | 49,959 | 49,959 |
| **Total** | **715,229** | **715,229** |

BTS date parsing was corrected for the actual source format. The candidate key `flight_date + carrier + flight_number + origin + destination` was complete and unique for all 544,003 records in this slice. No exact source-row duplicates or repeated selected-key groups were found. The only unmatched airport code observed was PBI (3,108 origin and 3,109 destination occurrences); those records were retained and flagged. All six Silver Delta paths passed read-back row-count verification. The user subsequently confirmed catalog registration was completed.

The Fabric notebooks currently reside in `My workspace`. That workspace cannot be connected to a Git provider. Export notebook definitions into this repository under `fabric/notebooks/`. Lakehouse Delta tables and raw source files are not Git artifacts and must remain in OneLake/local data storage.
