{{ config(materialized='table') }}

WITH date_bounds AS (
    SELECT MIN(flight_date) AS min_date, MAX(flight_date) AS max_date
    FROM {{ ref('stg_bts_ontime') }}
),
calendar AS (
    SELECT EXPLODE(SEQUENCE(min_date, max_date, INTERVAL 1 DAY)) AS calendar_date
    FROM date_bounds
    WHERE min_date IS NOT NULL
)
SELECT
    CAST(DATE_FORMAT(calendar_date, 'yyyyMMdd') AS INT) AS date_key,
    calendar_date AS full_date,
    YEAR(calendar_date) AS calendar_year,
    QUARTER(calendar_date) AS calendar_quarter,
    MONTH(calendar_date) AS calendar_month,
    DATE_FORMAT(calendar_date, 'MMMM') AS month_name,
    DAYOFMONTH(calendar_date) AS day_of_month,
    DAYOFWEEK(calendar_date) AS day_of_week,
    DATE_FORMAT(calendar_date, 'EEEE') AS day_name,
    CASE WHEN DAYOFWEEK(calendar_date) IN (1, 7) THEN 1 ELSE 0 END AS is_weekend
FROM calendar
UNION ALL
SELECT 0, CAST(NULL AS DATE), 0, 0, 0, 'Unknown', 0, 0, 'Unknown', 0
