-- Keep the question, parameters, expected columns, empty-result interpretation and next check.
-- 1. Which expected members have never reached an application attempt?
-- Write your query here.

PRAGMA foreign_keys = ON;

SELECT 
    bm.batch_id, 
    bm.member_id, 
    bm.planned_request_id, 
    bm.request_id
FROM batch_members bm
LEFT JOIN processing_requests pr ON bm.request_id = pr.request_id
LEFT JOIN processing_attempts pa ON pr.request_id = pa.request_id
WHERE bm.batch_id = :batch_id 
  AND pa.attempt_id IS NULL;

-- 2. Which request failed or stopped and later produced a verified result?
-- Write your query here.

SELECT 
    r.request_id,
    af.attempt_id AS failed_attempt_id,
    af.status AS failed_status,
    asucc.attempt_id AS succeeded_attempt_id,
    asucc.status AS succeeded_status
FROM processing_requests r
JOIN processing_attempts af ON r.request_id = af.request_id
JOIN processing_attempts asucc ON r.request_id = asucc.request_id
WHERE af.status IN ('failed', 'interrupted')
  AND asucc.status IN ('succeeded', 'reused')
  AND asucc.started_at > af.started_at;

-- 3. Which succeeded products have no location recorded as available?
-- Write your query here. Explain why this does not establish present filesystem state.
-- Database metadata only tracks catalogued historical status records; SQL queries 
-- alone cannot verify real-time physical file presence, permissions, or integrity on the filesystem.

SELECT 
    a.request_id,
    a.attempt_id,
    o.artifact_id,
    loc.local_path,
    loc.status AS location_status
FROM processing_attempts a
JOIN processing_outputs o ON a.attempt_id = o.attempt_id
JOIN processing_artifact_locations loc ON o.artifact_id = loc.artifact_id
WHERE a.status = 'succeeded'
  AND loc.status != 'available';

-- 4. Which members rely on old observations?
-- Write your query here. Bind :before and :batch_id; explain the timestamps used.
-- The timestamp used is `observed_at`, compared against the `:before` cutoff parameter to identify members whose latest recorded state is stale.
SELECT 
    bo.batch_id, 
    bo.member_id, 
    bo.observation_id, 
    bo.observed_at, 
    bo.state
FROM batch_observations bo
JOIN (
    SELECT batch_id, member_id, MAX(observation_id) AS max_obs_id
    FROM batch_observations
    WHERE batch_id = :batch_id
    GROUP BY batch_id, member_id
) latest ON bo.batch_id = latest.batch_id 
        AND bo.member_id = latest.member_id 
        AND bo.observation_id = latest.max_obs_id
WHERE bo.observed_at < :before;

-- Case A: Identify blocked members due to missing input files and check their location status
SELECT 
    m.member_id, 
    o.state AS observation_state, 
    o.reason, 
    pa.artifact_id AS missing_artifact_id, 
    l.local_path, 
    l.status AS location_status
FROM batch_members m
JOIN batch_observations o ON m.batch_id = o.batch_id AND m.member_id = o.member_id
LEFT JOIN processing_requests pr ON m.request_id = pr.request_id
LEFT JOIN processing_inputs pi ON pr.request_id = pi.request_id
LEFT JOIN processing_artifacts pa ON pi.artifact_id = pa.artifact_id
LEFT JOIN processing_artifact_locations l ON pa.artifact_id = l.artifact_id
WHERE o.observation_id = (
    SELECT MAX(x.observation_id) 
    FROM batch_observations x 
    WHERE x.batch_id = m.batch_id AND x.member_id = m.member_id
)
  AND (l.status IS NULL OR l.status <> 'available');

  -- Case B: Find requests with an interrupted, failed, or running attempt followed by a later producing/succeeded attempt
SELECT 
    r.request_id,
    af.attempt_id AS initial_attempt_id,
    af.status AS initial_status,
    af.started_at AS initial_started_at,
    asucc.attempt_id AS recovery_attempt_id,
    asucc.status AS recovery_status,
    asucc.started_at AS recovery_started_at
FROM processing_requests r
JOIN processing_attempts af ON r.request_id = af.request_id
JOIN processing_attempts asucc ON r.request_id = asucc.request_id
WHERE af.status IN ('failed', 'interrupted', 'running')
  AND asucc.status IN ('succeeded', 'reused')
  AND asucc.started_at > af.started_at;

  -- Task 8
SELECT 
    m.member_id,
    o.state AS latest_state,
    o.reason,
    l.local_path,
    l.status AS location_status
FROM batch_members m
JOIN batch_observations o ON m.batch_id = o.batch_id AND m.member_id = o.member_id
LEFT JOIN processing_requests pr ON m.request_id = pr.request_id
LEFT JOIN processing_inputs pi ON pr.request_id = pi.request_id
LEFT JOIN processing_artifacts pa ON pi.artifact_id = pa.artifact_id
LEFT JOIN processing_artifact_locations l ON pa.artifact_id = l.artifact_id
WHERE o.observation_id = (
    SELECT MAX(x.observation_id) 
    FROM batch_observations x 
    WHERE x.batch_id = m.batch_id AND x.member_id = m.member_id
)
  AND m.batch_id = :batch_id;