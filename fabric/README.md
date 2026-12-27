# Microsoft Fabric assets

This folder contains source-controlled definitions and documentation for the Fabric analytical platform.

## Current workspace state

- Workspace: `My workspace` (60-day Fabric trial).
- Lakehouse: `airline_lakehouse`.
- Implemented notebooks: `nb_01_bronze_ingestion` and `nb_02_silver_quality`.
- Bronze and Silver initial batch slice completed for BTS January 2026 and five OurAirports datasets.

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
    └── execution-evidence.md
```

The notebook files should be exported from Fabric and committed under `notebooks/`. This repository README documents the intended layout; notebook exports are not yet committed by this documentation change.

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
- Notebook outputs containing secrets or sensitive data.

Lakehouse metadata can be versioned with Fabric Git integration, but the underlying table and Files data are not tracked by Git. OneLake remains the data plane; GitHub stores source and definitions.
