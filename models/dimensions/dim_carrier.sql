{{ config(materialized='table') }}

WITH carriers AS (
    SELECT carrier_airline_id, MAX(carrier) AS carrier_name
    FROM {{ ref('stg_bts_ontime') }}
    WHERE carrier_airline_id IS NOT NULL
    GROUP BY carrier_airline_id
)
SELECT
    SHA2(carrier_airline_id, 256) AS carrier_key,
    carrier_airline_id,
    carrier_name,
    0 AS is_unknown
FROM carriers
UNION ALL
SELECT SHA2('UNKNOWN', 256), 'UNKNOWN', 'Unknown', 1
