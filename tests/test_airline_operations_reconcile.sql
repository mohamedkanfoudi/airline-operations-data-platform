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
        SUM(scheduled_operations) AS actual_operations
    FROM {{ ref('mart_airline_monthly_performance') }}
    GROUP BY calendar_year, month_number
)
SELECT
    e.calendar_year,
    e.month_number,
    e.expected_operations,
    a.actual_operations
FROM expected e
LEFT JOIN actual a
    ON e.calendar_year = a.calendar_year
    AND e.month_number = a.month_number
WHERE COALESCE(a.actual_operations, 0) <> e.expected_operations
