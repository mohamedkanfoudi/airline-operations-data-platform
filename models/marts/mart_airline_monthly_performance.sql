{{ config(materialized='table') }}

SELECT
    YEAR(flight_date) AS calendar_year,
    MONTH(flight_date) AS calendar_month,
    carrier_key,
    carrier,
    COUNT(*) AS total_operations,
    SUM(eligible_arrival_flag) AS eligible_arrivals,
    SUM(on_time_arrival_flag) AS on_time_arrivals,
    SUM(CASE WHEN eligible_arrival_flag = 1 AND on_time_arrival_flag = 0 THEN 1 ELSE 0 END) AS delayed_arrivals,
    CASE WHEN SUM(eligible_arrival_flag) = 0 THEN NULL
         ELSE SUM(on_time_arrival_flag) * 1.0 / SUM(eligible_arrival_flag) END AS on_time_arrival_rate
FROM {{ ref('fact_flight_performance') }}
GROUP BY YEAR(flight_date), MONTH(flight_date), carrier_key, carrier
