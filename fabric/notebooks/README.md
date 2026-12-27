# Fabric notebook exports

Export Fabric notebook definitions and place them in this directory:

- `nb_01_bronze_ingestion.ipynb`
- `nb_02_silver_quality.ipynb`

Before committing:
1. Export/download the notebook definition from Fabric.
2. Remove or clear cell outputs if they contain credentials, personal data, sensitive paths or unnecessary large results.
3. Confirm all secrets are read from secure configuration, never hardcoded.
4. Check that the notebook uses parameterized workspace/lakehouse configuration where practical.
5. Keep raw source CSVs and Delta data out of this directory.
6. Commit notebook source together with relevant documentation changes.

The Silver notebook export is available as a 34-cell consolidated notebook from the project conversation. The Fabric notebook currently runs in `My workspace`; native Fabric Git integration is unavailable for that workspace.
