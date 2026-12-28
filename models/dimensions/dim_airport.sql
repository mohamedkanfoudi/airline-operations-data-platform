{{ config(materialized='table') }}

WITH airports AS (
    SELECT
        airport_id,
        MAX(airport_ident) AS airport_ident,
        MAX(airport_name) AS airport_name,
        MAX(airport_type) AS airport_type,
        MAX(country_code) AS country_code,
        MAX(region_code) AS region_code,
        MAX(municipality) AS municipality,
        MAX(iata_code) AS iata_code,
        MAX(icao_code) AS icao_code,
        MAX(latitude) AS latitude,
        MAX(longitude) AS longitude
    FROM {{ ref('stg_airports') }}
    WHERE airport_id IS NOT NULL
    GROUP BY airport_id
)
SELECT
    SHA2(airport_id, 256) AS airport_key,
    airport_id,
    airport_ident,
    airport_name,
    airport_type,
    country_code,
    region_code,
    municipality,
    iata_code,
    icao_code,
    latitude,
    longitude,
    0 AS is_unknown
FROM airports
UNION ALL
SELECT
    SHA2('UNKNOWN', 256), 'UNKNOWN', 'UNKNOWN', 'Unknown', 'unknown',
    'UNKNOWN', 'UNKNOWN', 'Unknown', 'UNKNOWN', 'UNKNOWN',
    CAST(NULL AS DOUBLE), CAST(NULL AS DOUBLE), 1
