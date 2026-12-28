{{ config(materialized='table') }}

WITH resolved AS (
    SELECT
        f.*,
        COALESCE(d.date_key, 0) AS date_key,
        COALESCE(c.carrier_key, SHA2('UNKNOWN', 256)) AS carrier_key,
        COALESCE(o.airport_key, SHA2('UNKNOWN', 256)) AS origin_airport_key,
        COALESCE(a.airport_key, SHA2('UNKNOWN', 256)) AS destination_airport_key
    FROM {{ ref('stg_bts_ontime') }} f
    LEFT JOIN {{ ref('dim_date') }} d ON f.flight_date = d.full_date
    LEFT JOIN {{ ref('dim_carrier') }} c ON f.carrier_airline_id = c.carrier_airline_id
    LEFT JOIN {{ ref('dim_airport') }} o ON f.origin_airport_id = o.airport_id
    LEFT JOIN {{ ref('dim_airport') }} a ON f.destination_airport_id = a.airport_id
)
SELECT
    SHA2(CONCAT_WS('|', CAST(flight_date AS STRING), COALESCE(carrier, ''),
        COALESCE(flight_number, ''), COALESCE(origin_code, ''),
        COALESCE(destination_code, '')), 256) AS flight_key,
    date_key,
    carrier_key,
    origin_airport_key,
    destination_airport_key,
    flight_date,
    carrier,
    carrier_airline_id,
    tail_number,
    flight_number,
    origin_code,
    destination_code,
    taxi_out,
    taxi_in,
    scheduled_arrival_time,
    actual_arrival_time,
    arrival_delay_minutes,
    arrival_delay_minutes_nonnegative,
    actual_elapsed_time,
    air_time,
    distance_miles,
    cancelled_flag,
    cancellation_code,
    diverted_flag,
    carrier_delay,
    weather_delay,
    nas_delay,
    security_delay,
    late_aircraft_delay,
    dq_status,
    airport_reference_status,
    CASE WHEN cancelled_flag = 0 AND diverted_flag = 0
              AND actual_arrival_time IS NOT NULL AND arrival_delay_minutes IS NOT NULL
         THEN 1 ELSE 0 END AS eligible_arrival_flag,
    CASE WHEN cancelled_flag = 0 AND diverted_flag = 0
              AND actual_arrival_time IS NOT NULL AND arrival_delay_minutes IS NOT NULL
              AND arrival_delay_minutes <= 15
         THEN 1 ELSE 0 END AS on_time_arrival_flag,
    _ingestion_run_id,
    _ingestion_timestamp,
    _source_file,
    _source_system,
    silver_processed_at
FROM resolved
