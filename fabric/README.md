# Microsoft Fabric assets

This folder contains source-controlled definitions and documentation for the Fabric analytical platform.

## Current workspace state

- Workspace: `My workspace` (60-day Fabric trial).
- Lakehouse: `airline_lakehouse`.
- Implemented notebooks: `nb_01_bronze_ingestion` and `nb_02_silver_quality`.
- Bronze and Silver initial batch slice completed for BTS January 2026 and five OurAirports datasets.
- Notebook source files are committed under `notebooks/`; the OneLake data itself remains outside Git.

## Repository layout

```text
fabric/
├── README.md
├── notebooks/
│   ├── README.md
│   ├── nb_01_bronze_ingestion.ipynb
│   └── nb_02_silver_quality.ipynb
├── lakehouse/
│   └── README.md
└── docs/
    └── gold-model-design.md
```

## Next milestone

The January 2026 batch slice and dbt Gold baseline are implemented and user-validated, including all six singular dbt tests. The next active milestone is CDC-to-Fabric integration, starting with a tenant-specific compatibility spike. Read [CDC-to-Fabric integration plan](docs/CDC_TO_FABRIC_PLAN.md) before selecting a transport. Do not assume direct Redpanda-to-Fabric connectivity. After CDC is flowing, expand BTS months and revalidate the flight key across months. Power BI remains postponed.

## Git and data boundary

Fabric's native Git integration cannot be connected to `My workspace`. Until the project uses a standard Fabric workspace, notebook definitions are versioned here manually.

Commit:
- Notebook source and reusable Python/SQL code.
- Schemas, contracts, configuration templates and documentation.
- Small synthetic test fixtures only.

Do not commit:
- OneLake Delta table contents or Lakehouse Files data.
- Raw BTS/OurAirports source CSV files.
- Credentials, tokens, connection strings or local `.env` files.
- Notebook outputs containing secrets, sensitive values or unnecessary large result sets.

The current notebook exports include execution outputs and workspace-specific Lakehouse metadata. Review/clean those outputs and parameterize environment-specific identifiers as a source-quality follow-up. No obvious credential or local machine path was found in the initial automated scan.

Lakehouse metadata can be versioned with Fabric Git integration, but the underlying table and Files data are not tracked by Git. OneLake remains the data plane; GitHub stores source and definitions.
