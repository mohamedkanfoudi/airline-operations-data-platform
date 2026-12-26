-- Synthetic airline operational schema. Business updates and outbox writes
-- must be performed in the same PostgreSQL transaction by the application.
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE TABLE IF NOT EXISTS flights (
 flight_id UUID PRIMARY KEY DEFAULT gen_random_uuid(), carrier_code VARCHAR(3) NOT NULL,
 flight_number VARCHAR(8) NOT NULL, service_date DATE NOT NULL,
 origin_iata CHAR(3) NOT NULL, destination_iata CHAR(3) NOT NULL,
 scheduled_departure_utc TIMESTAMPTZ NOT NULL, scheduled_arrival_utc TIMESTAMPTZ NOT NULL,
 aircraft_registration VARCHAR(16), flight_status VARCHAR(32) NOT NULL DEFAULT 'SCHEDULED',
 aggregate_version BIGINT NOT NULL DEFAULT 1 CHECK (aggregate_version > 0),
 created_at TIMESTAMPTZ NOT NULL DEFAULT now(), updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
 CONSTRAINT ck_flights_distinct_airports CHECK (origin_iata <> destination_iata),
 CONSTRAINT ck_flights_status CHECK (flight_status IN ('SCHEDULED','BOARDING','DEPARTED','DELAYED','ARRIVED','CANCELLED','DIVERTED'))
);
CREATE INDEX IF NOT EXISTS ix_flights_service_date ON flights (service_date, carrier_code);
CREATE TABLE IF NOT EXISTS flight_events (
 event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(), flight_id UUID NOT NULL REFERENCES flights(flight_id),
 event_type VARCHAR(64) NOT NULL, event_sequence BIGINT NOT NULL CHECK (event_sequence > 0),
 event_time_utc TIMESTAMPTZ NOT NULL, event_payload JSONB NOT NULL,
 schema_version INTEGER NOT NULL DEFAULT 1 CHECK (schema_version > 0), created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
 CONSTRAINT uq_flight_event_sequence UNIQUE (flight_id, event_sequence)
);
CREATE INDEX IF NOT EXISTS ix_flight_events_flight_time ON flight_events (flight_id, event_time_utc);
CREATE TABLE IF NOT EXISTS outbox_events (
 event_id UUID PRIMARY KEY, aggregate_type VARCHAR(64) NOT NULL, aggregate_id UUID NOT NULL,
 aggregate_version BIGINT NOT NULL CHECK (aggregate_version > 0), event_type VARCHAR(64) NOT NULL,
 schema_version INTEGER NOT NULL DEFAULT 1 CHECK (schema_version > 0), payload JSONB NOT NULL,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now(), published_at TIMESTAMPTZ,
 CONSTRAINT uq_outbox_aggregate_version UNIQUE (aggregate_type, aggregate_id, aggregate_version)
);
CREATE INDEX IF NOT EXISTS ix_outbox_unpublished ON outbox_events (created_at) WHERE published_at IS NULL;
CREATE TABLE IF NOT EXISTS flight_status_projection (
 flight_id UUID PRIMARY KEY, current_status VARCHAR(32) NOT NULL,
 latest_event_sequence BIGINT NOT NULL CHECK (latest_event_sequence > 0),
 last_event_time_utc TIMESTAMPTZ NOT NULL, projection_updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
