# Fabric notebook source

The Fabric notebook definitions are committed in this directory:

- `nb_01_bronze_ingestion.ipynb`
- `nb_02_silver_quality.ipynb`

They are the source-controlled starting point for the Bronze and Silver batch slice. The live Fabric workspace remains the execution environment; OneLake Delta data is not stored in Git.

## Before promoting/reusing these notebooks

1. Review and clear execution outputs that are not needed for reproducibility.
2. Remove unnecessary persisted widget state and large result samples.
3. Parameterize workspace and Lakehouse identifiers rather than treating the current `My workspace` IDs as portable configuration.
4. Confirm all credentials are obtained from supported secure connections or secret configuration.
5. Re-run both notebooks in the target workspace and capture row-count/read-back evidence.
6. Commit any notebook changes from the local source files and keep the Fabric workspace in sync.

The current exports include execution outputs and workspace-specific Lakehouse metadata. An initial automated scan found no obvious credentials or local machine paths, but this is not a substitute for a manual review before publishing a polished release.

## Data boundary

Do not commit raw BTS/OurAirports CSV files, OneLake Delta table contents, local `.env` files, tokens, connection strings or sensitive operational data.
