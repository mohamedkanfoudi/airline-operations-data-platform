
{{ config(materialized='view') }}

SELECT
    TRIM(id) AS airport_id,
    TRIM(ident) AS airport_ident,
    LOWER(TRIM(type)) AS airport_type,
    TRIM(name) AS airport_name,

    TRY_CAST(latitude_deg AS DOUBLE) AS latitude,
    TRY_CAST(longitude_deg AS DOUBLE) AS longitude,
    TRY_CAST(elevation_ft AS DOUBLE) AS elevation_ft,

    TRIM(continent) AS continent,
    UPPER(TRIM(iso_country)) AS country_code,
    UPPER(TRIM(iso_region)) AS region_code,
    TRIM(municipality) AS municipality,

    UPPER(TRIM(iata_code)) AS iata_code,
    UPPER(TRIM(icao_code)) AS icao_code,
    UPPER(TRIM(gps_code)) AS gps_code,
    UPPER(TRIM(local_code)) AS local_code,

    LOWER(TRIM(scheduled_service)) AS scheduled_service,

    _ingestion_run_id,
    _ingestion_timestamp,
    _source_file,
    _source_system

FROM {{ source('dbo', 'silver_airports') }}
