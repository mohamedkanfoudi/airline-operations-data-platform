# Airline Operations Data Platform

An enterprise-style airline data engineering portfolio focused on correctness, failure recovery,
stream processing, CDC, backfills, governance, reliability and performance.

**Status:** planning and source validation only. No application implementation yet.

The project-control repository is:
https://github.com/mohamedkanfoudi/airline-platform-control

## Planned sources
- BTS Reporting Carrier On-Time Performance — historical US domestic flight performance.
- OurAirports — public-domain airport reference data.
- NOAA Aviation Weather Center — optional current METAR/TAF enrichment.
- Synthetic PostgreSQL operational database — CDC, events, outbox and CQRS exercises.

## Principles
- Failure-first engineering, not happy-path-only demos.
- Reproducible tests and recovery evidence.
- No secrets or large raw data in Git.
- Source schemas are not final until profiled.
- No cloud spend without an approved cost estimate.
