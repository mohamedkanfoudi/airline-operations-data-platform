SELECT *
FROM {{ ref('mart_airline_monthly_performance') }}
WHERE
    on_time_arrivals + delayed_arrivals <> eligible_arrivals
    OR on_time_arrivals > eligible_arrivals
    OR delayed_arrivals > eligible_arrivals
    OR cancellation_rate < 0
    OR cancellation_rate > 1
    OR diversion_rate < 0
    OR diversion_rate > 1
    OR on_time_arrival_rate < 0
    OR on_time_arrival_rate > 1
