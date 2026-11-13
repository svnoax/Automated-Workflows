def classify_member(context):
    if not isinstance(context, dict):
        return {'state': 'ready', 'reason': 'Ready'}
    if context.get('active_attempt'):
        return {'state': 'unresolved', 'reason': 'Execution is still recorded as active'}
    if context.get('verified_result'):
        return {'state': 'complete', 'reason': 'Output verified'}
    if context.get('missing_inputs'):
        return {'state': 'blocked', 'reason': 'Required inputs are unavailable'}
    if context.get('validation_error'):
        return {'state': 'failed', 'reason': 'Validation error'}
    
    last_attempt = context.get('last_attempt')
    attempts_used = context.get('attempts_used', 0)
    max_attempts = context.get('max_attempts', 1)
    
    if last_attempt and last_attempt.get('status') == 'interrupted' and last_attempt.get('error_code') == 'PROCESS_STOPPED_BEFORE_PUBLISH':
        if attempts_used < max_attempts:
            return {'state': 'ready', 'reason': 'Interrupted attempt can be retried'}
            
    if attempts_used >= max_attempts:
        return {'state': 'failed', 'reason': 'Attempt budget exhausted'}
        
    if last_attempt and last_attempt.get('status') in ('failed', 'interrupted'):
        return {'state': 'failed', 'reason': 'Last attempt failed'}
        
    return {'state': 'ready', 'reason': 'Inputs verified and budget permits'}

def verify_result(member, evidence):
    if not isinstance(evidence, dict) or not isinstance(member, dict):
        return False
    req_id = member.get('request_id') or member.get('planned_request_id')
    if req_id and evidence.get('request_id') != req_id:
        return False
    if not evidence.get('attempt_id') or not evidence.get('artifact_id'):
        return False
    size = evidence.get('size_bytes')
    if size is None or not isinstance(size, (int, float)) or size <= 0:
        return False
    if evidence.get('actual_size_bytes') != size:
        return False
    sha = evidence.get('sha256')
    actual_sha = evidence.get('actual_sha256')
    if not sha or not actual_sha or actual_sha != sha:
        return False
    if not evidence.get('catalogue_link_verified') or not evidence.get('grid_verified') or not evidence.get('provenance_verified'):
        return False
    return True

def summarize_batch(rows):
    latest = {}
    for row in rows:
        m_id = row['member_id']
        obs_id = row.get('observation_id')
        if obs_id is None:
            obs_id = -1
        if m_id not in latest or obs_id > latest[m_id]['observation_id']:
            latest[m_id] = {
                'member_id': m_id,
                'observation_id': obs_id,
                'state': row.get('state')
            }
            
    counts = {s: 0 for s in ('ready', 'complete', 'blocked', 'unresolved', 'failed', 'unobserved')}
    members = {s: [] for s in counts}
    
    for m_id, data in latest.items():
        state = data['state']
        obs_id = data['observation_id']
        if state is None or obs_id == -1:
            st = 'unobserved'
        else:
            st = state
        if st not in counts:
            counts[st] = 0
            members[st] = []
        counts[st] += 1
        members[st].append(m_id)
        
    for st in members:
        members[st].sort()
        
    expected = sum(counts.values())
    return {'expected': expected, 'counts': counts, 'members': members}