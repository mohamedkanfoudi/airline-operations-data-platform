CREATE TABLE IF NOT EXISTS consumer_message_failures (
    source_topic VARCHAR(249) NOT NULL,
    source_partition INTEGER NOT NULL,
    source_offset BIGINT NOT NULL,
    attempts INTEGER NOT NULL DEFAULT 0,
    last_error_type VARCHAR(255) NOT NULL,
    last_error_message TEXT NOT NULL,
    first_failed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    last_failed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (source_topic, source_partition, source_offset)
);

CREATE TABLE IF NOT EXISTS dead_letter_events (
    dead_letter_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    source_topic VARCHAR(249) NOT NULL,
    source_partition INTEGER NOT NULL,
    source_offset BIGINT NOT NULL,
    message_key TEXT,
    original_message TEXT,
    attempts INTEGER NOT NULL,
    error_type VARCHAR(255) NOT NULL,
    error_message TEXT NOT NULL,
    failed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_dead_letter_source
        UNIQUE (source_topic, source_partition, source_offset)
);
