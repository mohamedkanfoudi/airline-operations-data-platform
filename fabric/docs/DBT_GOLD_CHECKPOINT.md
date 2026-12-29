# Fabric dbt Gold checkpoint — 2026-12-29

## Runtime and source control
- Fabric-managed dbt job connected to the GitHub implementation repository.
- GitHub branch: `main`; project root contains `dbt_project.yml`.
- Lakehouse: `airline_lakehouse` in `My workspace`.
- The job reads the Silver Lakehouse sources and materializes the dbt models.
- User confirmed that the full dbt run completed successfully: all committed models and all six singular tests passed.
- GitHub is the source of truth for dbt SQL/YAML/tests. Edit in VS Code or GitHub, commit and push, then execute the connected project in Fabric. The Fabric dbt UI is the execution/configuration surface, not the general-purpose source editor.

## Models successfully executed

### Staging views
- `stg_bts_ontime`
- `stg_airports`

### Dimensions
| Model | Rows | Notes |
|---|---:|---|
| `dim_date` | 31 | January 2026 calendar |
| `dim_carrier` | 14 | Includes Unknown |
| `dim_airport` | 86,603 | Includes Unknown |

### Fact
- Model: `fact_flight_performance`
- Rows: 544,003
- Distinct flight keys: 544,003
- Unresolved date keys: 0
- Invalid carrier/origin/destination dimension keys: 0
- Airport reference exceptions are retained through Unknown dimension members rather than dropping flight records.

### Reporting marts
Airline monthly:
- 13 carrier-month rows.
- 544,003 scheduled operations.
- 517,222 eligible arrivals.
- 409,747 on-time arrivals.
- 107,475 delayed arrivals.
- Overall on-time arrival rate: approximately 79.22%.

Airport monthly:
- DESTINATION: 342 airport-month groups, 544,003 operations.
- ORIGIN: 341 airport-month groups, 544,003 operations.
- Origin arrival-delay KPIs are zero by design.

Both marts group at calendar year + month + business entity; airport mart additionally groups by activity type. Both duplicate-grain checks returned zero rows.

## dbt tests — all passed
The user confirmed all six singular tests completed successfully in Fabric:
1. Airline monthly grain uniqueness.
2. Airport monthly grain uniqueness.
3. Airline KPI consistency.
4. Airport KPI consistency.
5. Airline operations reconcile to fact.
6. Airport operations reconcile to fact.

## Scope limitations
- Metrics are validated for BTS January 2026 only.
- The five-column flight business key has not yet been validated across multiple months.
- These successful runs validate the current Fabric Lakehouse and current project configuration; they are not yet evidence of multi-environment promotion or CI deployment.

## Authoring and execution workflow
1. Pull the latest `main` branch into the local VS Code checkout (`git pull`).
2. Edit dbt SQL/YAML/tests locally in VS Code.
3. Run local checks where supported, then commit and push (`git add`, `git commit`, `git push`).
4. Run the connected GitHub project from the Fabric-managed dbt job and inspect the run output.
5. Do not edit a second, unsynchronized copy of the dbt project in Fabric.

Fabric's GitHub-connected dbt project requires `dbt_project.yml` at the repository root. Keep PATs, raw CSVs, OneLake data and workspace credentials out of Git.

## Power BI consumption decision — 2026-12-29

The first Power BI semantic model/report is intentionally based on the flight-level dimensional star schema only:
- `fact_flight_performance`
- `dim_date`
- `dim_carrier`
- `dim_airport`

**Do not include `mart_airline_monthly_performance` or `mart_airport_monthly_performance` in the current semantic model/report.** Both marts remain implemented and tested Gold outputs; they are retained for possible future use, not deleted or deprecated. This is a deliberate reporting-scope decision so the current report calculates its KPIs from the flight-level fact and uses dimensions for filtering and grouping.

Use measures based on existing fact columns: operations, eligible arrivals, on-time arrivals, delayed arrivals, cancellation/diversion counts and rates, average arrival delay, taxi/air time and delay-cause minutes. Use `dim_date`, `dim_carrier` and `dim_airport` for report slicing and grouping, respecting origin/destination role semantics. The validated dataset currently covers BTS January 2026 only.

## Power BI status — deferred
Power BI semantic model/report work is intentionally postponed. Preserve the existing semantic model, visuals and the fact-and-dimension-only design decision; do not spend the next milestone adding visuals or polishing the report. When Power BI resumes, use `fact_flight_performance`, `dim_date`, `dim_carrier` and `dim_airport`; keep the monthly marts out of the current report.

## Next active milestone
Resume the local operational engineering proof in the control/implementation workstream:
1. Implement a deterministic flight command path that updates the flight, appends `flight_events` and inserts `outbox_events` in one PostgreSQL transaction.
2. Implement deterministic CQRS projection rebuild from `flight_events`.
3. Automate Debezium connector configuration/registration and add a focused CDC delivery, duplicate-delivery and restart integration test.
4. After these local paths are reproducible, evaluate a secure, supported and costed CDC-to-Fabric ingestion bridge. Resume Power BI later; continue dbt docs/lineage, CI quality gates and multi-month validation as subsequent hardening.

**Deferred:** automated rollback/atomicity tests, including injected failures between the transactional writes. The command path must still use one PostgreSQL transaction; deferring its dedicated failure-injection tests does not mean accepting partial writes. Revisit these tests during a later reliability-hardening pass.

## Cost guardrail
No F2 capacity, Warehouse or other paid resource is approved by this checkpoint.
