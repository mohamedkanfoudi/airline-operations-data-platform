WITH expected AS (
    SELECT calendar_year, calendar_month, activity_type, airport_key, COUNT(*) AS total_operations
    FROM (
        SELECT YEAR(flight_date) AS calendar_year, MONTH(flight_date) AS calendar_month,
               'ORIGIN' AS activity_type, origin_airport_key AS airport_key
        FROM {{ ref('fact_flight_performance') }}
        UNION ALL
        SELECT YEAR(flight_date), MONTH(flight_date), 'DESTINATION', destination_airport_key
        FROM {{ ref('fact_flight_performance') }}
    ) activity
    GROUP BY calendar_year, calendar_month, activity_type, airport_key
),
actual AS (
    SELECT calendar_year, calendar_month, activity_type, airport_key, total_operations
    FROM {{ ref('mart_airport_monthly_performance') }}
)
SELECT
    COALESCE(e.calendar_year, a.calendar_year) AS calendar_year,
    COALESCE(e.calendar_month, a.calendar_month) AS calendar_month,
    COALESCE(e.activity_type, a.activity_type) AS activity_type,
    COALESCE(e.airport_key, a.airport_key) AS airport_key,
    e.total_operations AS expected_operations,
    a.total_operations AS actual_operations
FROM expected e
FULL OUTER JOIN actual a
  ON e.calendar_year = a.calendar_year
 AND e.calendar_month = a.calendar_month
 AND e.activity_type = a.activity_type
 AND e.airport_key = a.airport_key
WHERE COALESCE(e.total_operations, -1) <> COALESCE(a.total_operations, -1)
