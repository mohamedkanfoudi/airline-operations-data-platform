SELECT calendar_year, calendar_month, activity_type, airport_key, COUNT(*) AS row_count
FROM {{ ref('mart_airport_monthly_performance') }}
GROUP BY calendar_year, calendar_month, activity_type, airport_key
HAVING COUNT(*) > 1
