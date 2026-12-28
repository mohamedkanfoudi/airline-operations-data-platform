{{ config(materialized='table') }}

WITH airport_activity AS (

    SELECT
        date_key,
        origin_airport_key AS airport_key,
        'ORIGIN' AS activity_type,
        flight_key,
        cancelled_flag,
        diverted_flag,
        CAST(NULL AS DOUBLE) AS arrival_delay_minutes,
        taxi_out AS taxi_minutes,
        distance_miles
    FROM {{ ref('fact_flight_performance') }}

    UNION ALL

    SELECT
        date_key,
        destination_airport_key AS airport_key,
        'DESTINATION' AS activity_type,
        flight_key,
        cancelled_flag,
        diverted_flag,
        arrival_delay_minutes,
        taxi_in AS taxi_minutes,
        distance_miles
    FROM {{ ref('fact_flight_performance') }}
),

aggregated AS (
    SELECT
        d.year AS calendar_year,
        d.month_number,
        a.airport_key,
        ap.iata_code,
        ap.airport_name,
        a.activity_type,

        COUNT(*) AS scheduled_operations,

        SUM(CASE WHEN a.cancelled_flag = 1 THEN 1 ELSE 0 END)
            AS cancelled_flights,

        SUM(CASE WHEN a.diverted_flag = 1 THEN 1 ELSE 0 END)
            AS diverted_flights,

        SUM(
            CASE
                WHEN a.activity_type = 'DESTINATION'
                 AND a.cancelled_flag = 0
                 AND a.diverted_flag = 0
                 AND a.arrival_delay_minutes IS NOT NULL
                THEN 1 ELSE 0
            END
        ) AS eligible_arrivals,

        SUM(
            CASE
                WHEN a.activity_type = 'DESTINATION'
                 AND a.cancelled_flag = 0
                 AND a.diverted_flag = 0
                 AND a.arrival_delay_minutes IS NOT NULL
                 AND a.arrival_delay_minutes < 15
                THEN 1 ELSE 0
            END
        ) AS on_time_arrivals,

        SUM(
            CASE
                WHEN a.activity_type = 'DESTINATION'
                 AND a.cancelled_flag = 0
                 AND a.diverted_flag = 0
                 AND a.arrival_delay_minutes >= 15
                THEN 1 ELSE 0
            END
        ) AS delayed_arrivals,

        AVG(
            CASE
                WHEN a.activity_type = 'DESTINATION'
                 AND a.cancelled_flag = 0
                 AND a.diverted_flag = 0
                THEN a.arrival_delay_minutes
            END
        ) AS average_arrival_delay_minutes,

        AVG(a.distance_miles) AS average_distance_miles,
        AVG(a.taxi_minutes) AS average_taxi_minutes

    FROM airport_activity a
    LEFT JOIN {{ ref('dim_date') }} d
        ON a.date_key = d.date_key
    LEFT JOIN {{ ref('dim_airport') }} ap
        ON a.airport_key = ap.airport_key

    GROUP BY
        d.year,
        d.month_number,
        a.airport_key,
        ap.iata_code,
        ap.airport_name,
        a.activity_type
)

SELECT
    *,
    on_time_arrivals * 1.0 / NULLIF(eligible_arrivals, 0)
        AS on_time_arrival_rate
FROM aggregated
