
{{ config(materialized='table') }}

WITH carriers AS (
    SELECT
        carrier_airline_id,
        MIN(carrier) AS carrier_code
    FROM {{ ref('stg_bts_ontime') }}
    WHERE carrier_airline_id IS NOT NULL
    GROUP BY carrier_airline_id
)

SELECT
    SHA2(CONCAT('CARRIER:', carrier_airline_id), 256) AS carrier_key,
    carrier_airline_id,
    carrier_code,
    FALSE AS is_unknown

FROM carriers

UNION ALL

SELECT
    SHA2('CARRIER:UNKNOWN', 256) AS carrier_key,
    CAST(NULL AS STRING) AS carrier_airline_id,
    'UNKNOWN' AS carrier_code,
    TRUE AS is_unknown
