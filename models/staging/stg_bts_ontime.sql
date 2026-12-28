
{{ config(materialized='view') }}

SELECT
    -- Flight identity
    flight_date,
    TRIM(carrier) AS carrier,
    NULLIF(TRIM(op_carrier_airline_id), '') AS carrier_airline_id,
    NULLIF(TRIM(tail_number), '') AS tail_number,
    TRIM(flight_number) AS flight_number,

    -- Airport identity
    TRIM(origin_airport_id) AS origin_airport_id,
    UPPER(TRIM(origin)) AS origin_code,
    TRIM(dest_airport_id) AS destination_airport_id,
    UPPER(TRIM(destination)) AS destination_code,

    -- Flight performance
    taxi_out,
    taxi_in,
    crs_arr_time AS scheduled_arrival_time,
    arr_time AS actual_arrival_time,
    arr_delay AS arrival_delay_minutes,
    arr_delay_new AS arrival_delay_minutes_nonnegative,
    actual_elapsed_time,
    air_time,
    distance AS distance_miles,

    -- Operational status
    CAST(cancelled AS INT) AS cancelled_flag,
    cancellation_code,
    CAST(diverted AS INT) AS diverted_flag,

    -- Delay causes
    carrier_delay,
    weather_delay,
    nas_delay,
    security_delay,
    late_aircraft_delay,

    -- Data quality
    dq_missing_flight_date,
    dq_missing_carrier,
    dq_missing_origin,
    dq_missing_destination,
    dq_invalid_distance,
    dq_invalid_cancelled,
    dq_invalid_diverted,
    dq_status,
    origin_exists,
    destination_exists,
    airport_reference_status,

    -- Data lineage
    _ingestion_run_id,
    _ingestion_timestamp,
    _source_file,
    _source_system,
    silver_processed_at

FROM {{ source('dbo', 'silver_bts_ontime') }}
