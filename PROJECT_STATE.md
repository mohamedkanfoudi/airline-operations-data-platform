# Project State

**As of:** 2026-12-28  
**Status:** Local CDC/event consumer foundation implemented and exercised; Fabric Bronze/Silver batch MVP completed; Gold/dbt/Power BI remain  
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


## Fabric batch MVP progress — 2026-12-27

The first batch-based analytical slice is now running in Microsoft Fabric.

### Completed
- Fabric Lakehouse `airline_lakehouse` created in the 60-day trial workspace.
- Six Bronze Delta datasets loaded from BTS January 2026 and OurAirports CSVs.
- Bronze counts: BTS 544,003; airports 86,602; airport_frequencies 30,427; countries 249; regions 3,989; runways 49,959.
- Silver PySpark notebook implemented with source date parsing, standardized columns, quality flags, candidate-key analysis and airport-reference validation.
- Selected candidate key for the tested BTS slice: `flight_date, carrier, flight_number, origin, destination`; 544,003 complete and distinct keys.
- No exact duplicate source rows or repeated selected-key groups were found in the tested slice.
- Airport reference exceptions were isolated to PBI (3,108 origin and 3,109 destination occurrences) and retained/flagged.
- Six Silver Delta datasets were written and read back successfully (715,229 rows total).
- Silver catalog registration was subsequently completed by the user.

### Fabric notebook/source status
- `fabric/notebooks/nb_01_bronze_ingestion.ipynb` and `fabric/notebooks/nb_02_silver_quality.ipynb` are committed to the implementation repository (commit `8534b0797503171c9cb0ed8a1f6fb5e59eec2d46`).
- The committed exports contain execution outputs and workspace-specific Lakehouse identifiers. An initial scan found no obvious credentials or local machine paths; output cleanup and parameterization remain source-quality follow-ups.

### Gold design checkpoint — 2026-12-28
- Added `fabric/docs/gold-model-design.md` (commit `692ecee20cb32992e6731aba6a600669263f00ee`).
- Proposed fact grain: one BTS-reported flight operation/leg per row.
- Proposed dimensions: date, carrier and role-playing airport; cancellation code remains a raw attribute until its mapping is verified.
- KPI definitions explicitly separate cancellations, diversions, eligible arrivals and on-time arrivals.
- The five-column business key is validated only for January 2026 and must be re-tested across multiple months.
- Preferred compatibility experiment: Fabric-managed dbt Lakehouse adapter against the existing Lakehouse; not yet run or approved as final architecture.

### Next analytical milestones
1. Run the dbt/Fabric compatibility spike in the actual workspace; prove read, Delta materialization, tests, auth and capacity cost.
2. Implement dbt staging/Gold fact and dimensions only after the spike passes.
3. Reconcile fact/mart totals and publish the Power BI semantic model/report.
4. Add CI/CD and environment promotion after the source project and target are stable.

### Data and workspace boundaries
- Lakehouse data, Delta tables and raw CSV files remain in OneLake/local data storage, not Git.
- The current workspace is `My workspace`; it cannot be connected to Git integration. Use repository-managed notebook source files now. Move to a standard Fabric workspace before enabling native Fabric Git integration.


## Resume checkpoint — 2026-12-28

- Implementation repository has committed Bronze and Silver notebook source files; do not repeat notebook export unless the user has made further local changes.
- Gold dimensional design is documented in `fabric/docs/gold-model-design.md`.
- Next action is a small dbt/Fabric compatibility spike, preferably using the managed `dbt-fabricspark` Lakehouse adapter against the existing `airline_lakehouse`. Confirm the option is available in the user's workspace, then test one source read, one Delta model write, one source test and one model test.
- Do not create a Warehouse or start F2 capacity unless the spike proves it is required and a cost estimate is accepted.
- Existing Bronze/Silver source notebook outputs and workspace IDs need cleanup/parameterization before a polished reusable release.


## Real-time source and Eventhouse scope decision — 2026-12-28
- The historical Gold product remains based on BTS January 2026 plus OurAirports; no third-party API is required to begin Gold.
- The 14-day API recollection may refer to OAG Flight Info API's evaluation trial (14 days, 100 hits). Its evaluation licence restricts copying substantial data into a secondary database and derivative use, so it is not approved as a Bronze source. Confirm identity and licence before considering any other API.
- Keep PostgreSQL/Debezium/Redpanda/Python as the operational streaming source. Synthetic events must remain explicitly labelled and separate from BTS historical facts.
- Decision: plan Fabric Eventstream → Eventhouse/KQL as a later real-time analytics extension for CDC status events, event-time analysis and operational dashboards. Do not create duplicate BTS Gold facts in Eventhouse.
- Eventhouse work is gated on Gold completion, a supported secure CDC-to-Fabric bridge proof, replay/order/schema validation and a capacity-cost check. No F2 start or paid resource without explicit estimate and approval.
- Immediate next milestone remains dbt/Fabric compatibility spike, then dbt staging and Gold models using fabric/docs/gold-model-design.md.
