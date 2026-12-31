-- =====================================================================
-- QuishGuard Intercept (SUB-0160) — Sample Local Seed Data
-- Run AFTER database/schema.sql in a local development database ONLY.
-- Note: password_hash values below are clearly marked placeholders;
-- replace them with real Werkzeug/bcrypt hashes once auth is wired.
-- =====================================================================

USE quishguard_intercept;

-- Sample accounts (IGNORE prevents duplicate errors if re-run)
INSERT IGNORE INTO users (full_name, email, password_hash, role, is_active)
VALUES
    ('Demo Admin', 'admin@quishguard.local', 'PLACEHOLDER_HASH_REPLACE_IN_PHASE3', 'admin', 1),
    ('Demo Student', 'student@quishguard.local', 'PLACEHOLDER_HASH_REPLACE_IN_PHASE3', 'user', 1);

-- Placeholder ML model entry (Phase 3 will register the trained artifact)
INSERT IGNORE INTO ml_models (
    model_name, algorithm, version, artifact_path,
    accuracy, precision_score, recall_score, f1_score,
    dataset_name, is_active, trained_at
)
VALUES (
    'quishguard_rf_baseline',
    'random_forest',
    '0.1.0-placeholder',
    'models/quishguard_rf_baseline.pkl',
    NULL, NULL, NULL, NULL,
    'pending_phase3_dataset',
    0,
    NULL
);

-- One safe sample scan (inactive text only — never auto-visited)
INSERT INTO scans (
    user_id, model_id, input_type, raw_payload, canonical_url,
    url_scheme, domain, shannon_entropy, encoding_depth, hop_count,
    final_url, payload_rule_score, ml_score, context_score,
    total_risk_score, verdict, hard_block_triggered, explanation,
    scan_latency_ms, status
)
SELECT
    u.user_id,
    m.model_id,
    'url',
    'https://example.com/safe-demo',
    'https://example.com/safe-demo',
    'https',
    'example.com',
    3.4500,
    0,
    1,
    'https://example.com/safe-demo',
    0.00,
    5.00,
    4.00,
    2.75,
    'allow',
    0,
    'Sample seed scan: no risky rules matched, low entropy, public domain.',
    120,
    'completed'
FROM users u
JOIN ml_models m ON m.model_name = 'quishguard_rf_baseline' AND m.version = '0.1.0-placeholder'
WHERE u.email = 'student@quishguard.local'
  AND NOT EXISTS (
      SELECT 1 FROM scans WHERE raw_payload = 'https://example.com/safe-demo'
  );

-- Sample redirect hop for the seed scan
INSERT INTO redirect_hops (
    scan_id, hop_number, source_url, destination_url,
    resolved_ip, http_status, is_ssrf_blocked, block_reason, response_time_ms
)
SELECT
    s.scan_id,
    1,
    'https://example.com/safe-demo',
    'https://example.com/safe-demo',
    '93.184.216.34',
    200,
    0,
    NULL,
    85
FROM scans s
WHERE s.raw_payload = 'https://example.com/safe-demo'
  AND NOT EXISTS (
      SELECT 1 FROM redirect_hops r WHERE r.scan_id = s.scan_id AND r.hop_number = 1
  );

-- Sample audit log entry
INSERT INTO audit_logs (user_id, scan_id, action, actor_ip, outcome, details)
SELECT
    s.user_id,
    s.scan_id,
    'SEED_SCAN_INSERTED',
    '127.0.0.1',
    'success',
    JSON_OBJECT('note', 'Phase 1 local database verification sample')
FROM scans s
WHERE s.raw_payload = 'https://example.com/safe-demo'
  AND NOT EXISTS (
      SELECT 1 FROM audit_logs a WHERE a.scan_id = s.scan_id AND a.action = 'SEED_SCAN_INSERTED'
  );
