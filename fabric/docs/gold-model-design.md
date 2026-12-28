# Gold dimensional model — design proposal

**Status:** Proposed; no Gold tables implemented yet  
**Source slice:** BTS Reporting Carrier On-Time Performance, January 2026, plus OurAirports reference snapshot  
**Decision gate:** Complete the dbt/Fabric execution compatibility spike before choosing final materialization settings.

## 1. Analytical scope and source limitations

The first product is a US domestic airline on-time performance analysis based on the BTS reporting-carrier dataset. It is not a global flight-tracking feed and does not represent every airline or every flight worldwide. The BTS dataset describes reported nonstop domestic operations and includes scheduled/actual arrival information, cancellations, diversions and delay causes.

The current validated slice contains 544,003 BTS rows for January 2026. The five-column candidate key `flight_date + carrier + flight_number + origin + destination` was complete and unique in this slice only. Revalidate uniqueness across multiple months before treating it as a durable multi-month business key.

The OurAirports snapshot has no matching IATA reference row for code `PBI` in this load. Do not invent an airport dimension record or silently drop those flights. Preserve the source airport code and map the dimension relationship to an explicit Unknown/Unresolved member until a trusted reference source resolves it.

## 2. Fact grain

### `fact_flight_performance`

**One row per BTS-reported operating flight leg / scheduled flight operation.**

The fact must preserve one input BTS row per grain. Do not aggregate before this fact table. Retain the source business-key columns for reconciliation:

- `flight_date`
- `carrier`
- `flight_number`
- `origin`
- `destination`

Use `op_carrier_airline_id` as an additional carrier identifier where populated. Do not replace the tested key until a multi-month uniqueness test confirms the revised key.

Proposed fact attributes and foreign keys:

- `date_key`
- `carrier_key`
- `origin_airport_key`
- `destination_airport_key`
- `flight_number` (degenerate dimension)
- `tail_number` (degenerate dimension; actual aircraft identifier in the report)
- `origin_code`, `destination_code` (retain source codes, including unresolved codes)
- `cancellation_code` (retain raw source code; decode only after validating the source code mapping)
- `airport_reference_status`, `dq_status`
- Source lineage fields where available: source file/month, ingestion run ID and processing timestamp. Do not fabricate lineage columns if Silver does not yet provide them.

Proposed numeric/flag columns, subject to source-type validation:

- `taxi_out_minutes`, `taxi_in_minutes`
- `scheduled_arrival_hhmm`, `actual_arrival_hhmm`
- `arrival_delay_minutes` (raw signed `arr_delay`; early arrival is negative)
- `arrival_delay_minutes_nonnegative` (source `arr_delay_new`, where available; do not use it to decide whether a flight was on time)
- `actual_elapsed_minutes`, `air_time_minutes`, `distance_miles`
- `cancelled_flag`, `diverted_flag`
- `carrier_delay_minutes`, `weather_delay_minutes`, `nas_delay_minutes`, `security_delay_minutes`, `late_aircraft_delay_minutes`

Keep source NULLs meaningful. In particular, a missing arrival delay is not zero; cancelled or diverted flights may not have a normal scheduled-destination arrival delay.

## 3. Dimensions

### `dim_date`

One row per calendar date. Generate from the observed flight-date range and include date key (YYYYMMDD), full date, year, quarter, month number/name, day of month, day of week and weekend flag. The first slice contains January 2026 only; design the generation to support future months without hand-maintained rows.

### `dim_carrier`

One row per distinct BTS operating/reporting carrier identity. Use `op_carrier_airline_id` as the preferred natural identifier where valid, with carrier code retained as a descriptive attribute. Do not assume a two-character carrier code is globally unique across all time. If carrier ID is missing, retain an explicit unresolved member and preserve the source code in the fact.

### `dim_airport`

One row per airport from the OurAirports reference snapshot, keyed by a deterministic surrogate derived from its stable source identifier or normalized IATA code. Include IATA code, ICAO/ident codes, airport name, type, municipality, country, region, latitude, longitude, elevation and scheduled-service indicator where available.

Use the same dimension twice in the fact model as role-playing relationships: origin airport and destination airport. For unmatched codes, map the foreign key to a designated Unknown/Unresolved row while retaining the original source code and quality status in the fact. Do not populate the Unknown row with guessed airport attributes.

### Cancellation reason

Keep `cancellation_code` as a raw fact attribute in the first release. Add `dim_cancellation_reason` only after the exact source code values and authoritative descriptions have been checked. This avoids hard-coding an unverified code dictionary.

## 4. KPI definitions

Use explicit, separately named measures. Do not conflate cancelled, diverted, and delayed operations.

- **Total scheduled operations:** count of fact rows.
- **Cancelled operations:** count where `cancelled_flag = 1`.
- **Cancellation rate:** cancelled operations / total scheduled operations.
- **Diverted operations:** count where `diverted_flag = 1`.
- **Diversion rate:** diverted operations / total scheduled operations.
- **Eligible arrivals:** rows with a non-NULL `arrival_delay_minutes`, excluding cancelled and diverted operations.
- **On-time arrivals:** eligible arrivals where `arrival_delay_minutes < 15`. BTS defines on-time arrival as arriving less than 15 minutes after the published arrival time.
- **On-time arrival rate:** on-time arrivals / eligible arrivals. Expose the numerator and denominator so the business can see the population behind the percentage.
- **Delayed arrivals (15+ minutes):** eligible arrivals where `arrival_delay_minutes >= 15`.
- **Average arrival delay:** average signed `arrival_delay_minutes` over eligible arrivals. Do not replace early arrivals with zero.
- **Average taxi-out / taxi-in / air-time:** average of the respective non-NULL measure, with units in minutes.
- **Delay-cause minutes:** separate sums for the five reported cause columns. Do not assume their sum must equal total arrival delay; retain source semantics and NULLs.

For the first release, do not publish departure punctuality because the January source extract used here does not include departure delay fields.

## 5. Gold outputs

Initial Gold outputs:

1. `fact_flight_performance` — flight-level fact at the grain above.
2. `dim_date`
3. `dim_carrier`
4. `dim_airport`
5. `mart_airline_monthly_performance` — carrier/month aggregation with total operations, cancellations, diversions, eligible arrivals, on-time arrivals, delayed arrivals, on-time rate and average arrival delay.
6. `mart_airport_monthly_performance` — airport/month aggregation with role-aware origin and destination activity. Keep origin and destination metrics distinct; do not combine them into one ambiguous airport count.

Build the marts from the fact and dimensions, not directly from raw BTS again. Preserve the flight-level fact for drill-through and reconciliation.

## 6. Data quality and reconciliation gates

The Gold build must fail or quarantine appropriately when:

- the fact grain key is NULL or duplicated;
- required date/carrier/route attributes are missing;
- a dimension natural key is duplicated;
- fact foreign keys do not resolve to a dimension or the explicit Unknown member;
- flags contain values other than 0/1;
- distance or time measures violate documented bounds;
- mart totals do not reconcile to the underlying fact for the same filters.

The current January acceptance baseline is 544,003 fact rows, subject to the existing Silver dataset and source snapshot. Reconcile total operations, cancellations, diversions, eligible arrivals and on-time arrivals between Silver, Gold fact and marts. Store query/test evidence.

## 7. dbt and Fabric execution spike — mandatory before Gold implementation

Preferred first experiment: use the existing Lakehouse and test the Fabric-managed dbt Lakehouse adapter (`dbt-fabricspark`) against the registered Silver tables. This keeps the initial architecture Delta/Lakehouse-first and avoids creating a Warehouse unless the spike shows a concrete reason to use one.

The spike must prove all of the following in the actual workspace:

1. A dbt job can be created and run in the user's workspace/trial.
2. The selected adapter can read a registered Silver Delta table.
3. A simple model can be materialized as a Lakehouse Delta table in OneLake.
4. A source test and a model test execute and return expected results.
5. dbt docs/manifest artifacts or equivalent run lineage can be retained in GitHub.
6. Authentication uses a supported connection and no secrets are committed.
7. Runtime, capacity consumption, elapsed time and any required F2 spend are recorded.

If the Lakehouse adapter cannot meet the acceptance criteria, evaluate a Fabric Warehouse target with `dbt-fabric` as the fallback. Do not write dbt models against the Lakehouse SQL analytics endpoint: it is read-only for transformation workloads.

The dbt job runtime and adapter versions are managed by Fabric and may change. Record the actual adapter/runtime versions shown in the workspace at execution time rather than pinning assumptions from this design document.

## 8. Implementation boundaries

- Fabric PySpark owns ingestion, raw-to-Silver normalization and source-quality preparation.
- dbt owns SQL staging/intermediate/Gold analytical models, tests and documentation after the compatibility spike.
- Do not duplicate business transformations in both PySpark and dbt.
- Power BI consumes the published Gold model; KPI logic should be defined once and exposed through the semantic model.
- No F2 capacity or other paid resource is started until the exact task, estimated spend and stop condition are agreed.
- Do not commit raw source CSVs, OneLake data, credentials or secret-bearing notebook outputs to Git.

## References

- BTS data profile and reporting scope: https://transtats.bts.gov/DatabaseInfo.asp?QO_VQ=EFD&Yv0x=D
- BTS on-time and delay field definitions: https://transtats.bts.gov/Fields.asp?gnoyr_VQ=FGK
- BTS glossary: https://transtats.bts.gov/printglossary.asp
- Microsoft Fabric dbt job supported adapters/runtime: https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-overview
- Microsoft Fabric dbt patterns: https://learn.microsoft.com/en-us/fabric/data-factory/common-dbt-job-patterns
