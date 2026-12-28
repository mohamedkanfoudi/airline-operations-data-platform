
{{ config(materialized='table') }}

SELECT
    SHA2(CONCAT('AIRPORT:', airport_id), 256) AS airport_key,
    airport_id,
    airport_ident,
    airport_type,
    airport_name,
    latitude,
    longitude,
    elevation_ft,
    continent,
    country_code,
    region_code,
    municipality,
    iata_code,
    icao_code,
    gps_code,
    local_code,
    scheduled_service,
    FALSE AS is_unknown

FROM {{ ref('stg_airports') }}
WHERE airport_id IS NOT NULL

UNION ALL

SELECT
    SHA2('AIRPORT:UNKNOWN', 256) AS airport_key,
    CAST(NULL AS STRING) AS airport_id,
    CAST(NULL AS STRING) AS airport_ident,
    'unknown' AS airport_type,
    'Unknown / Unresolved Airport' AS airport_name,
    CAST(NULL AS DOUBLE) AS latitude,
    CAST(NULL AS DOUBLE) AS longitude,
    CAST(NULL AS DOUBLE) AS elevation_ft,
    CAST(NULL AS STRING) AS continent,
    CAST(NULL AS STRING) AS country_code,
    CAST(NULL AS STRING) AS region_code,
    CAST(NULL AS STRING) AS municipality,
    CAST(NULL AS STRING) AS iata_code,
    CAST(NULL AS STRING) AS icao_code,
    CAST(NULL AS STRING) AS gps_code,
    CAST(NULL AS STRING) AS local_code,
    CAST(NULL AS STRING) AS scheduled_service,
    TRUE AS is_unknown
