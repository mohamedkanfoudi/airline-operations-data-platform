WITH expected AS (
    SELECT YEAR(flight_date) AS calendar_year, MONTH(flight_date) AS calendar_month,
           carrier_key, COUNT(*) AS total_operations
    FROM {{ ref('fact_flight_performance') }}
    GROUP BY YEAR(flight_date), MONTH(flight_date), carrier_key
),
actual AS (
    SELECT calendar_year, calendar_month, carrier_key, total_operations
    FROM {{ ref('mart_airline_monthly_performance') }}
)
SELECT
    COALESCE(e.calendar_year, a.calendar_year) AS calendar_year,
    COALESCE(e.calendar_month, a.calendar_month) AS calendar_month,
    COALESCE(e.carrier_key, a.carrier_key) AS carrier_key,
    e.total_operations AS expected_operations,
    a.total_operations AS actual_operations
FROM expected e
FULL OUTER JOIN actual a
  ON e.calendar_year = a.calendar_year
 AND e.calendar_month = a.calendar_month
 AND e.carrier_key = a.carrier_key
WHERE COALESCE(e.total_operations, -1) <> COALESCE(a.total_operations, -1)
