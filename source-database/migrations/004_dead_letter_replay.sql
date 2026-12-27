ALTER TABLE dead_letter_events
    ADD COLUMN IF NOT EXISTS replay_status VARCHAR(16) NOT NULL DEFAULT 'PENDING',
    ADD COLUMN IF NOT EXISTS replay_attempts INTEGER NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS replayed_at TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS replay_error TEXT,
    ADD COLUMN IF NOT EXISTS replayed_topic VARCHAR(249),
    ADD COLUMN IF NOT EXISTS replayed_partition INTEGER,
    ADD COLUMN IF NOT EXISTS replayed_offset BIGINT;

ALTER TABLE dead_letter_events
    DROP CONSTRAINT IF EXISTS ck_dead_letter_replay_status;

ALTER TABLE dead_letter_events
    ADD CONSTRAINT ck_dead_letter_replay_status
    CHECK (replay_status IN ('PENDING', 'IN_PROGRESS', 'PUBLISHED', 'FAILED'));

CREATE INDEX IF NOT EXISTS ix_dead_letter_replay_pending
    ON dead_letter_events (dead_letter_id)
    WHERE replay_status IN ('PENDING', 'FAILED');
