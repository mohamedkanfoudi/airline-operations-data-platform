SELECT
    calendar_year,
    month_number,
    airport_key,
    activity_type,
    COUNT(*) AS duplicate_count
FROM {{ ref('mart_airport_monthly_performance') }}
GROUP BY calendar_year, month_number, airport_key, activity_type
HAVING COUNT(*) > 1
