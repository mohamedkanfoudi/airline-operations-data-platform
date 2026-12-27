# Source Validation Plan

Source validation runs alongside implementation; it must not block the synthetic operational foundation. Local files are already staged outside Git, but presence alone is not source acceptance.

## Current local inventory (2026-12-27)

The sibling data directory `D:\Airline-project\data` contains:

- `airports/airports.csv`
- `airports/runways.csv`
- `airports/countries.csv`
- `airports/regions.csv`
- `airports/airport-frequencies.csv`
- `bts/T_ONTIME_REPORTING_2026_01.csv`

These files remain outside the repository. Observed headers were inspected during setup. Full profiling, checksums, row counts, key uniqueness, referential coverage and source acceptance are still required before production-style ingestion. Never commit the raw files.

## BTS — historical flight performance

- Source: https://www.transtats.bts.gov/PREZIP/
- Initial local slice: January 2026 `T_ONTIME_REPORTING_2026_01.csv`.
- Validate source URL, retrieval timestamp, archive/file checksum, file size, encoding, row count, headers and date range.
- Profile nulls, duplicates, candidate composite keys, numeric ranges, cancellation/diversion semantics and airport codes.
- Confirm date/time fields and delay semantics before modeling.
- Coverage is US domestic reporting-carrier on-time performance, not global flight tracking.
- Do not assume a unique key before profiling. Do not commit raw CSV or archives.

## OurAirports — reference dimensions

- Source: https://ourairports.com/data/
- Local snapshots: airports, runways, countries, regions and airport frequencies.
- Record retrieval timestamp, source revision if available, file checksums, row counts and exact headers.
- Validate primary-key uniqueness, foreign-key coverage, code nullability, scheduled-service values, coordinate ranges and closed-runway flags.
- Preserve source identifiers; do not assume IATA and ICAO codes are interchangeable.
- Public-domain data; quality/fitness is not guaranteed by publisher.

## NOAA Aviation Weather Center — optional enrichment

- Docs: https://aviationweather.gov/data/api/
- Defer until the core Fabric Gold model and dashboard work.
- Validate METAR and TAF endpoints, sample JSON, optional fields, timestamps, station identifiers, request constraints and response errors.
- API database history is limited; persist snapshots if historical analysis is required.
- Include request timestamp, response status, query parameters and raw response for reproducibility.

## Synthetic PostgreSQL

- Deterministic operational source for CDC and failure drills.
- Flight aggregate, append-only flight events, transactional outbox and CQRS projection.
- Use transactionally assigned aggregate version/event sequence. Do not infer ordering from timestamps alone.
- Keep synthetic operational data clearly separate from BTS historical facts.

## Fabric ingestion contract

For each accepted input, retain:
- source name and source version/retrieval timestamp;
- original filename/path and checksum;
- ingestion run ID and ingestion timestamp;
- schema version and file format;
- row counts and rejected/quarantined counts.

## Output artifacts

Store only small sanitized samples, schemas/contracts, profiling summaries and checksums in Git. Keep large raw files outside Git. Record accepted, deferred and rejected sources in the control repository.
