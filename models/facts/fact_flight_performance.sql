
{{ config(materialized='table') }}

WITH flights AS (
    SELECT *
    FROM {{ ref('stg_bts_ontime') }}
),

enriched AS (
    SELECT
        f.*,

        d.date_key,
        c.carrier_key,
        o.airport_key AS origin_airport_key,
        a.airport_key AS destination_airport_key

    FROM flights f

    LEFT JOIN {{ ref('dim_date') }} d
        ON f.flight_date = d.full_date

    LEFT JOIN {{ ref('dim_carrier') }} c
        ON f.carrier_airline_id = c.carrier_airline_id
       AND c.is_unknown = FALSE

    LEFT JOIN {{ ref('dim_airport') }} o
        ON f.origin_code = o.iata_code
       AND o.is_unknown = FALSE

    LEFT JOIN {{ ref('dim_airport') }} a
        ON f.destination_code = a.iata_code
       AND a.is_unknown = FALSE
)

SELECT
    -- Stable flight business key
    SHA2(
        CONCAT_WS(
            '|',
            CAST(flight_date AS STRING),
            carrier,
            flight_number,
            origin_code,
            destination_code
        ),
        256
    ) AS flight_key,

    -- Dimension foreign keys
    COALESCE(
        date_key,
        -1
    ) AS date_key,

    COALESCE(
        carrier_key,
        SHA2('CARRIER:UNKNOWN', 256)
    ) AS carrier_key,

    COALESCE(
        origin_airport_key,
        SHA2('AIRPORT:UNKNOWN', 256)
    ) AS origin_airport_key,

    COALESCE(
        destination_airport_key,
        SHA2('AIRPORT:UNKNOWN', 256)
    ) AS destination_airport_key,

    -- Flight identity
    flight_date,
    carrier,
    carrier_airline_id,
    flight_number,
    tail_number,

    -- Original airport references
    origin_airport_id,
    origin_code,
    destination_airport_id,
    destination_code,

    -- Flight performance
    taxi_out,
    taxi_in,
    scheduled_arrival_time,
    actual_arrival_time,
    arrival_delay_minutes,
    arrival_delay_minutes_nonnegative,
    actual_elapsed_time,
    air_time,
    distance_miles,

    -- Operational status
    cancelled_flag,
    cancellation_code,
    diverted_flag,

    -- Delay causes
    carrier_delay,
    weather_delay,
    nas_delay,
    security_delay,
    late_aircraft_delay,

    -- Data quality and lineage
    dq_status,
    airport_reference_status,
    origin_exists,
    destination_exists,
    dq_missing_flight_date,
    dq_missing_carrier,
    dq_missing_origin,
    dq_missing_destination,
    dq_invalid_distance,
    dq_invalid_cancelled,
    dq_invalid_diverted,

    _ingestion_run_id,
    _ingestion_timestamp,
    _source_file,
    _source_system,
    silver_processed_at

FROM enriched
