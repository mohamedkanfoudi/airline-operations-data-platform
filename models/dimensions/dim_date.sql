
{{ config(materialized='table') }}

WITH date_bounds AS (
    SELECT
        MIN(flight_date) AS min_date,
        MAX(flight_date) AS max_date
    FROM {{ ref('stg_bts_ontime') }}
),

calendar AS (
    SELECT
        EXPLODE(
            SEQUENCE(min_date, max_date, INTERVAL 1 DAY)
        ) AS full_date
    FROM date_bounds
)

SELECT
    CAST(DATE_FORMAT(full_date, 'yyyyMMdd') AS INT) AS date_key,
    full_date,
    YEAR(full_date) AS year,
    QUARTER(full_date) AS quarter,
    MONTH(full_date) AS month_number,
    DATE_FORMAT(full_date, 'MMMM') AS month_name,
    DAY(full_date) AS day_of_month,
    DAYOFWEEK(full_date) AS day_of_week,
    DATE_FORMAT(full_date, 'EEEE') AS day_name,
    CASE
        WHEN DAYOFWEEK(full_date) IN (1, 7) THEN TRUE
        ELSE FALSE
    END AS is_weekend

FROM calendar
