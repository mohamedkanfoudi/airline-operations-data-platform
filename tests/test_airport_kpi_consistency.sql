SELECT *
FROM {{ ref('mart_airport_monthly_performance') }}
WHERE
    (
        activity_type = 'ORIGIN'
        AND (
            eligible_arrivals <> 0
            OR on_time_arrivals <> 0
            OR delayed_arrivals <> 0
            OR on_time_arrival_rate IS NOT NULL
        )
    )
    OR
    (
        activity_type = 'DESTINATION'
        AND (
            on_time_arrivals + delayed_arrivals <> eligible_arrivals
            OR on_time_arrival_rate < 0
            OR on_time_arrival_rate > 1
        )
    )
