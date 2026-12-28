WITH expected AS (
    SELECT
        d.year AS calendar_year,
        d.month_number,
        COUNT(*) AS expected_operations
    FROM {{ ref('fact_flight_performance') }} f
    JOIN {{ ref('dim_date') }} d
        ON f.date_key = d.date_key
    GROUP BY d.year, d.month_number
),
actual AS (
    SELECT
        calendar_year,
        month_number,
        activity_type,
        SUM(scheduled_operations) AS actual_operations
    FROM {{ ref('mart_airport_monthly_performance') }}
    GROUP BY calendar_year, month_number, activity_type
)
SELECT
    e.calendar_year,
    e.month_number,
    t.activity_type,
    e.expected_operations,
    a.actual_operations
FROM expected e
CROSS JOIN (
    SELECT 'ORIGIN' AS activity_type
    UNION ALL
    SELECT 'DESTINATION' AS activity_type
) t
LEFT JOIN actual a
    ON e.calendar_year = a.calendar_year
    AND e.month_number = a.month_number
    AND t.activity_type = a.activity_type
WHERE COALESCE(a.actual_operations, 0) <> e.expected_operations
