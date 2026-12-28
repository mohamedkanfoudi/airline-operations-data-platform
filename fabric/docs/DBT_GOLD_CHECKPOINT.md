# Fabric dbt Gold checkpoint — 2026-12-28

## Runtime and target
- Fabric-managed dbt job.
- Lakehouse: `airline_lakehouse` in `My workspace`.
- dbt reads Silver Lakehouse tables and successfully materializes Delta models.
- A dbt project baseline is now committed at repository root: `dbt_project.yml`, `models/sources.yml`, staging, dimensions, fact, marts, `models/schema.yml` and six singular tests under `tests/`. The SQL was reconstructed from the validated design in the project conversation; compare it with the working Fabric dbt models before relying on it.

## Models implemented and validated

### Staging views
- `stg_bts_ontime`
- `stg_airports`

### Dimensions
| Model | Validated rows | Notes |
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

Both marts group at calendar year + month + business entity; airport mart additionally groups by activity type. The previous daily-grain issue caused by grouping on date_key was corrected. Both duplicate-grain validation queries returned zero rows.

## Important scope limitations
- All metrics above are validated for BTS January 2026 only.
- The five-column flight business key has not yet been validated across multiple months.
- Six singular dbt tests have been committed under `tests/` but have not yet been run in Fabric:
  1. Airline monthly grain uniqueness.
  2. Airport monthly grain uniqueness.
  3. Airline KPI consistency.
  4. Airport KPI consistency.
  5. Airline operations reconcile to fact.
  6. Airport operations reconcile to fact.

## GitHub source strategy
Fabric dbt jobs can run a GitHub-hosted dbt project by pulling a selected branch each run. Current documented GitHub-mode limitations:
- `dbt_project.yml` must be at the GitHub repository root; nested dbt project directories are not supported.
- Authentication currently requires a classic GitHub PAT.
- Fabric runs the project; authoring/editing the GitHub-connected project happens in GitHub or a local editor, not in the Fabric UI.

Intended layout in this existing implementation repository:
- `dbt_project.yml`
- `models/`
- `tests/`
- optional `macros/`, `seeds/`, `snapshots/`

Keep the PAT, raw CSVs, OneLake Delta data and workspace credentials out of Git. The existing `My workspace` cannot use Fabric workspace Git integration, but this is separate from connecting the dbt job itself to a GitHub project.

## Next steps
1. Connect the existing dbt job to this GitHub repository using the root-level `dbt_project.yml`.
2. Compare the committed SQL with the working Fabric models, validate adapter compatibility and run `dbt parse` / `dbt build`.
3. Investigate and fix any failures; do not assume the six tests pass until run results confirm it.
4. Build the Power BI semantic model and report.
