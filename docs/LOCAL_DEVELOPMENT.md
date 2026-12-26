# Local Development Stack

Services: PostgreSQL 16 with logical WAL, Redpanda Kafka API, and Debezium Kafka Connect 2.7.

Redpanda is a local development broker to keep the feedback loop inexpensive. It is not a claim of full operational equivalence with a managed cloud broker. Cloud Event Hubs remains a later decision.

```bash
cp .env.example .env
docker compose config
docker compose up -d
docker compose ps
curl http://localhost:8083/connectors
```

Endpoints: PostgreSQL localhost:5432, broker localhost:19092, Kafka Connect REST localhost:8083.

Stop without deleting data: `docker compose down`.

Destructive reset (deletes local database volume): `docker compose down -v`.

The example password is local-only. Never commit .env. SQL init scripts run only when the PostgreSQL data volume is first created. This is a development baseline, not production hardening. Connector registration and failure drills are subsequent tasks.
