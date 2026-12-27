# Lakehouse

Current Lakehouse: `airline_lakehouse`.

The Lakehouse contains Bronze and Silver Delta data in OneLake. Its underlying table data and Files content must not be committed to Git.

Record reproducibility metadata here when the model stabilizes:
- Logical table names and schemas.
- Bronze/Silver path conventions.
- Source-to-target mappings.
- Data contracts and quality rules.
- Workspace-independent configuration keys (never secrets).

The Lakehouse's metadata definition can be source-controlled through Fabric Git integration after moving the project to a standard Fabric workspace. Lakehouse table and Files data are not versioned by Fabric Git.
