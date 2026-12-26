# Project State

**Status:** Planning complete enough to begin local foundation; no application code yet.  
**Control repository:** https://github.com/mohamedkanfoudi/airline-platform-control

## Agreed sources
- BTS Reporting Carrier On-Time Performance: historical US domestic flight performance.
- OurAirports: airport reference data.
- NOAA Aviation Weather Center: optional METAR/TAF enrichment.
- Synthetic PostgreSQL: operational events, CDC, outbox and CQRS.

## Engineering scope
Failure-first enterprise data platform: implement capabilities, inject realistic failures, diagnose, recover, prove correctness and retain test evidence. See docs/ENGINEERING_EXECUTION.md.

## Current status
- Repository structure and initial README are present.
- No source data downloaded.
- No operational database or application code implemented.
- No CI pipeline executed.
- No Azure resources provisioned.

## Rules
- Do not commit secrets, bulk source data or unlicensed datasets.
- Use local development first.
- Cloud spending requires an explicit estimate and approval.
- Keep control-repository PROJECT_STATE.md synchronized after milestones.
