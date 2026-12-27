CREATE TABLE IF NOT EXISTS processed_events (
    event_id UUID PRIMARY KEY,
    aggregate_type VARCHAR(64) NOT NULL,
    aggregate_id UUID NOT NULL,
    aggregate_version BIGINT NOT NULL,
    event_type VARCHAR(64) NOT NULL,
    processing_status VARCHAR(16) NOT NULL
        CHECK (processing_status IN ('APPLIED', 'IGNORED')),
    processed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_processed_aggregate_version
        UNIQUE (aggregate_type, aggregate_id, aggregate_version)
);
