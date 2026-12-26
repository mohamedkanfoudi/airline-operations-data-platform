# Commit Conventions

Use planning IDs from the control repository.

Format:
`C### TYPE: concise imperative objective`

Types:
- FEAT: capability
- TEST: automated test or deliberate failure injection
- FIX: defect correction/recovery
- DOCS: architecture, ADR, runbook or evidence
- INFRA: local/cloud infrastructure and CI/CD
- PERF: measured performance optimization

A commit should be reviewable and have an acceptance criterion. For each major capability, separate implementation, failure injection, recovery and proof when practical. Do not pad the history with meaningless commits or claim a test passed without execution evidence.
