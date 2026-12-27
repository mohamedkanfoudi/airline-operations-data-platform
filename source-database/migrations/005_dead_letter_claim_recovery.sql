ALTER TABLE dead_letter_events
    ADD COLUMN IF NOT EXISTS replay_started_at TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS ix_dead_letter_stale_claims
    ON dead_letter_events (replay_started_at)
    WHERE replay_status = 'IN_PROGRESS';
