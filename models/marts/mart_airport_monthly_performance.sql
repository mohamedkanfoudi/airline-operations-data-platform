{{ config(materialized='table') }}

WITH airport_activity AS (
    SELECT
        YEAR(flight_date) AS calendar_year,
        MONTH(flight_date) AS calendar_month,
        'ORIGIN' AS activity_type,
        origin_airport_key AS airport_key,
        origin_code AS airport_code,
        COUNT(*) AS total_operations,
        CAST(0 AS BIGINT) AS eligible_arrivals,
        CAST(0 AS BIGINT) AS on_time_arrivals,
        CAST(0 AS BIGINT) AS delayed_arrivals
    FROM {{ ref('fact_flight_performance') }}
    GROUP BY YEAR(flight_date), MONTH(flight_date), origin_airport_key, origin_code
    UNION ALL
    SELECT
        YEAR(flight_date), MONTH(flight_date), 'DESTINATION',
        destination_airport_key, destination_code, COUNT(*),
        SUM(eligible_arrival_flag), SUM(on_time_arrival_flag),
        SUM(CASE WHEN eligible_arrival_flag = 1 AND on_time_arrival_flag = 0 THEN 1 ELSE 0 END)
    FROM {{ ref('fact_flight_performance') }}
    GROUP BY YEAR(flight_date), MONTH(flight_date), destination_airport_key, destination_code
)
SELECT
    calendar_year, calendar_month, activity_type, airport_key, airport_code,
    total_operations, eligible_arrivals, on_time_arrivals, delayed_arrivals,
    CASE WHEN eligible_arrivals = 0 THEN NULL
         ELSE on_time_arrivals * 1.0 / eligible_arrivals END AS on_time_arrival_rate
FROM airport_activity
