SELECT *
FROM {{ ref('mart_airport_monthly_performance') }}
WHERE total_operations < 0
   OR eligible_arrivals < 0
   OR on_time_arrivals < 0
   OR delayed_arrivals < 0
   OR eligible_arrivals > total_operations
   OR on_time_arrivals > eligible_arrivals
   OR delayed_arrivals > eligible_arrivals
   OR (activity_type = 'ORIGIN' AND (eligible_arrivals <> 0 OR on_time_arrivals <> 0 OR delayed_arrivals <> 0))
   OR (activity_type = 'DESTINATION' AND on_time_arrivals + delayed_arrivals <> eligible_arrivals)
   OR (on_time_arrival_rate IS NOT NULL AND (on_time_arrival_rate < 0 OR on_time_arrival_rate > 1))
