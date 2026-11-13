-- Write all three table definitions using SCHEMA_CONTRACT.md.
-- The completed support/ schemas describe previous labs only.

PRAGMA foreign_keys = ON;

CREATE TABLE batches (
    batch_id TEXT PRIMARY KEY NOT NULL,
    manifest_json TEXT NOT NULL CHECK (json_valid(manifest_json)),
    created_at TEXT NOT NULL
);

CREATE TABLE batch_members (
    batch_id TEXT NOT NULL,
    member_id TEXT NOT NULL,
    planned_request_id TEXT NOT NULL,
    request_id TEXT,
    spec_json TEXT NOT NULL CHECK (json_valid(spec_json)),
    PRIMARY KEY (batch_id, member_id),
    UNIQUE (batch_id, planned_request_id),
    FOREIGN KEY (batch_id) REFERENCES batches(batch_id),
    FOREIGN KEY (request_id) REFERENCES processing_requests(request_id)
);

CREATE TABLE batch_observations (
    observation_id INTEGER PRIMARY KEY AUTOINCREMENT,
    batch_id TEXT NOT NULL,
    member_id TEXT NOT NULL,
    observed_at TEXT NOT NULL,
    state TEXT NOT NULL CHECK (state IN ('ready', 'complete', 'blocked', 'unresolved', 'failed')),
    reason TEXT NOT NULL CHECK (length(reason) > 0),
    attempt_id TEXT,
    evidence_json TEXT NOT NULL CHECK (json_valid(evidence_json)),
    FOREIGN KEY (batch_id, member_id) REFERENCES batch_members(batch_id, member_id),
    FOREIGN KEY (attempt_id) REFERENCES processing_attempts(attempt_id),
    CHECK (length(reason) > 0)
);

CREATE INDEX idx_batch_observations_member_obs ON batch_observations(batch_id, member_id, observation_id);