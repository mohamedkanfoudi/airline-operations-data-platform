SELECT
    calendar_year,
    month_number,
    carrier_key,
    COUNT(*) AS duplicate_count
FROM {{ ref('mart_airline_monthly_performance') }}
GROUP BY calendar_year, month_number, carrier_key
HAVING COUNT(*) > 1
