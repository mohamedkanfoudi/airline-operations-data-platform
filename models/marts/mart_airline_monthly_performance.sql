{{ config(materialized='table') }}

WITH monthly AS (
    SELECT
        d.year AS calendar_year,
        d.month_number,
        f.carrier_key,
        c.carrier_code,

        COUNT(*) AS scheduled_operations,

        SUM(CASE WHEN f.cancelled_flag = 1 THEN 1 ELSE 0 END)
            AS cancelled_flights,

        SUM(CASE WHEN f.diverted_flag = 1 THEN 1 ELSE 0 END)
            AS diverted_flights,

        SUM(
            CASE
                WHEN f.cancelled_flag = 0
                 AND f.diverted_flag = 0
                 AND f.arrival_delay_minutes IS NOT NULL
                THEN 1 ELSE 0
            END
        ) AS eligible_arrivals,

        SUM(
            CASE
                WHEN f.cancelled_flag = 0
                 AND f.diverted_flag = 0
                 AND f.arrival_delay_minutes IS NOT NULL
                 AND f.arrival_delay_minutes < 15
                THEN 1 ELSE 0
            END
        ) AS on_time_arrivals,

        SUM(
            CASE
                WHEN f.cancelled_flag = 0
                 AND f.diverted_flag = 0
                 AND f.arrival_delay_minutes >= 15
                THEN 1 ELSE 0
            END
        ) AS delayed_arrivals,

        AVG(
            CASE
                WHEN f.cancelled_flag = 0 AND f.diverted_flag = 0
                THEN f.arrival_delay_minutes
            END
        ) AS average_arrival_delay_minutes,

        AVG(f.taxi_out) AS average_taxi_out_minutes,
        AVG(f.taxi_in) AS average_taxi_in_minutes,
        AVG(f.air_time) AS average_air_time_minutes,

        SUM(COALESCE(f.carrier_delay, 0)) AS carrier_delay_minutes,
        SUM(COALESCE(f.weather_delay, 0)) AS weather_delay_minutes,
        SUM(COALESCE(f.nas_delay, 0)) AS nas_delay_minutes,
        SUM(COALESCE(f.security_delay, 0)) AS security_delay_minutes,
        SUM(COALESCE(f.late_aircraft_delay, 0)) AS late_aircraft_delay_minutes

    FROM {{ ref('fact_flight_performance') }} f
    LEFT JOIN {{ ref('dim_date') }} d
        ON f.date_key = d.date_key
    LEFT JOIN {{ ref('dim_carrier') }} c
        ON f.carrier_key = c.carrier_key

    GROUP BY
        d.year,
        d.month_number,
        f.carrier_key,
        c.carrier_code
)

SELECT
    *,
    cancelled_flights * 1.0 / NULLIF(scheduled_operations, 0)
        AS cancellation_rate,

    diverted_flights * 1.0 / NULLIF(scheduled_operations, 0)
        AS diversion_rate,

    on_time_arrivals * 1.0 / NULLIF(eligible_arrivals, 0)
        AS on_time_arrival_rate

FROM monthly
