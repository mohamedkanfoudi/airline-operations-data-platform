SELECT calendar_year, calendar_month, carrier_key, COUNT(*) AS row_count
FROM {{ ref('mart_airline_monthly_performance') }}
GROUP BY calendar_year, calendar_month, carrier_key
HAVING COUNT(*) > 1
