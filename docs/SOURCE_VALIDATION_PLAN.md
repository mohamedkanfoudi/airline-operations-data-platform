# Source Validation Plan

Source validation runs in parallel with local foundation work; it must not block synthetic PostgreSQL/CDC design.

## BTS — historical flight performance
- Source: https://www.transtats.bts.gov/PREZIP/
- Validate one representative monthly archive first.
- Record retrieval timestamp, exact URL, archive checksum, extracted file size, headers, row count, date range and encoding.
- Profile nulls, duplicates, candidate keys, numeric ranges and cancellation/diversion semantics.
- Coverage is US domestic reporting-carrier on-time performance, not global flight tracking.
- Do not commit bulk archives or raw CSVs.

## OurAirports — reference dimensions
- Source: https://ourairports.com/data/
- Validate airports, runways, countries, regions and airport frequencies.
- Record headers, row counts, primary-key uniqueness, foreign-key coverage, code nullability and update timestamp.
- Public-domain data; quality/fitness is not guaranteed by publisher.
- Preserve source identifiers; do not assume IATA and ICAO codes are interchangeable.

## NOAA Aviation Weather Center — optional enrichment
- Docs: https://aviationweather.gov/data/api/
- Validate METAR and TAF endpoints, sample JSON, optional fields, timestamps, station identifiers, request constraints and response errors.
- API database history is limited; persist snapshots if historical analysis is required.
- Include request timestamp, response status, query parameters and raw response for reproducibility.

## Synthetic PostgreSQL
- This is the deterministic operational source for CDC and failure drills.
- Design flight aggregate, append-only flight events, transactional outbox and CQRS projection.
- Use transactionally assigned aggregate version/event sequence. Do not infer ordering from timestamps alone.
- Include deterministic seed data and scenario-specific generators.

## Output artifacts
Store only small, sanitized samples, schema/contracts, profiling summaries and checksums in Git. Keep large raw files outside Git. Record accepted, deferred and rejected sources in the control repository.
