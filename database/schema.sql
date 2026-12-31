-- =====================================================================
-- QuishGuard Intercept (SUB-0160) — Phase 1 MySQL Database Schema
-- Author: Patel Tanay Manish (25DCE090) — System Architect & Security Lead
-- Target: MySQL 8.0+ | Storage Engine: InnoDB | Charset: utf8mb4
-- Design: 6 tables in Third Normal Form (3NF)
--   1. users          (account & role records)
--   2. ml_models      (trained Scikit-learn model registry)
--   3. scans          (every submitted URL or QR code scan)
--   4. redirect_hops  (SSRF-checked redirect chain, max 5 hops)
--   5. rule_hits      (individual security/heuristic rule matches)
--   6. audit_logs     (append-only security & admin event trail)
-- =====================================================================

-- Create the database safely (idempotent: skips if it already exists)
CREATE DATABASE IF NOT EXISTS quishguard_intercept
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE quishguard_intercept;

-- ---------------------------------------------------------------------
-- 1. users: Stores registered user and admin accounts.
-- Passwords are stored ONLY as salted hashes (never plain text).
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
    user_id       INT UNSIGNED    NOT NULL AUTO_INCREMENT,
    full_name     VARCHAR(100)    NOT NULL,
    email         VARCHAR(150)    NOT NULL,
    password_hash VARCHAR(255)    NOT NULL,
    role          ENUM('user', 'admin') NOT NULL DEFAULT 'user',
    is_active     TINYINT(1)      NOT NULL DEFAULT 1,
    created_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP
                                  ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT pk_users PRIMARY KEY (user_id),
    CONSTRAINT uq_users_email UNIQUE (email),
    CONSTRAINT chk_users_is_active CHECK (is_active IN (0, 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- 2. ml_models: Tracks trained ML model versions (Random Forest / XGBoost)
-- so every scan can record which model version scored it.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ml_models (
    model_id        INT UNSIGNED    NOT NULL AUTO_INCREMENT,
    model_name      VARCHAR(100)    NOT NULL,
    algorithm       ENUM('random_forest', 'xgboost', 'other') NOT NULL DEFAULT 'random_forest',
    version         VARCHAR(30)     NOT NULL,
    artifact_path   VARCHAR(255)    NOT NULL,
    accuracy        DECIMAL(5, 4)   NULL,
    precision_score DECIMAL(5, 4)   NULL,
    recall_score    DECIMAL(5, 4)   NULL,
    f1_score        DECIMAL(5, 4)   NULL,
    dataset_name    VARCHAR(150)    NULL,
    is_active       TINYINT(1)      NOT NULL DEFAULT 0,
    trained_at      TIMESTAMP       NULL,
    created_at      TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_ml_models PRIMARY KEY (model_id),
    CONSTRAINT uq_ml_models_name_version UNIQUE (model_name, version),
    CONSTRAINT chk_ml_models_accuracy CHECK (accuracy IS NULL OR (accuracy >= 0 AND accuracy <= 1)),
    CONSTRAINT chk_ml_models_precision CHECK (precision_score IS NULL OR (precision_score >= 0 AND precision_score <= 1)),
    CONSTRAINT chk_ml_models_recall CHECK (recall_score IS NULL OR (recall_score >= 0 AND recall_score <= 1)),
    CONSTRAINT chk_ml_models_f1 CHECK (f1_score IS NULL OR (f1_score >= 0 AND f1_score <= 1)),
    CONSTRAINT chk_ml_models_is_active CHECK (is_active IN (0, 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- 3. scans: Central table for each URL or QR-code inspection.
-- Zero-exposure rule: payloads/URLs are stored as inactive text only.
-- Weighted score formula (0-100):
--   0.40 * payload_rule_score + 0.35 * ml_score + 0.25 * context_score
-- Hard-block override forces verdict = 'block' for confirmed SQLi/XSS.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS scans (
    scan_id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id              INT UNSIGNED    NULL,
    model_id             INT UNSIGNED    NULL,
    input_type           ENUM('url', 'qr_image') NOT NULL,
    qr_image_ref         VARCHAR(255)    NULL,
    raw_payload          TEXT            NOT NULL,
    canonical_url        TEXT            NULL,
    url_scheme           VARCHAR(20)     NULL,
    domain               VARCHAR(255)    NULL,
    shannon_entropy      DECIMAL(6, 4)   NULL,
    encoding_depth       TINYINT UNSIGNED NOT NULL DEFAULT 0,
    hop_count            TINYINT UNSIGNED NOT NULL DEFAULT 0,
    final_url            TEXT            NULL,
    payload_rule_score   DECIMAL(5, 2)   NOT NULL DEFAULT 0.00,
    ml_score             DECIMAL(5, 2)   NOT NULL DEFAULT 0.00,
    context_score        DECIMAL(5, 2)   NOT NULL DEFAULT 0.00,
    total_risk_score     DECIMAL(5, 2)   NOT NULL DEFAULT 0.00,
    verdict              ENUM('allow', 'warn', 'quarantine', 'block') NOT NULL DEFAULT 'allow',
    hard_block_triggered TINYINT(1)      NOT NULL DEFAULT 0,
    explanation          TEXT            NULL,
    scan_latency_ms      INT UNSIGNED    NULL,
    status               ENUM('pending', 'completed', 'failed') NOT NULL DEFAULT 'completed',
    created_at           TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_scans PRIMARY KEY (scan_id),
    CONSTRAINT fk_scans_user
        FOREIGN KEY (user_id) REFERENCES users (user_id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_scans_model
        FOREIGN KEY (model_id) REFERENCES ml_models (model_id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT chk_scans_hop_count CHECK (hop_count <= 5),
    CONSTRAINT chk_scans_payload_score CHECK (payload_rule_score >= 0 AND payload_rule_score <= 100),
    CONSTRAINT chk_scans_ml_score CHECK (ml_score >= 0 AND ml_score <= 100),
    CONSTRAINT chk_scans_context_score CHECK (context_score >= 0 AND context_score <= 100),
    CONSTRAINT chk_scans_total_score CHECK (total_risk_score >= 0 AND total_risk_score <= 100),
    CONSTRAINT chk_scans_hard_block CHECK (hard_block_triggered IN (0, 1)),

    INDEX idx_scans_user_id (user_id),
    INDEX idx_scans_model_id (model_id),
    INDEX idx_scans_domain (domain),
    INDEX idx_scans_verdict (verdict),
    INDEX idx_scans_created_at (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- 4. redirect_hops: Stores each step of the SSRF-hardened redirect trace
-- (maximum 5 hops per scan). resolved_ip holds IPv4 or IPv6 (45 chars).
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS redirect_hops (
    hop_id           BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
    scan_id          BIGINT UNSIGNED  NOT NULL,
    hop_number       TINYINT UNSIGNED NOT NULL,
    source_url       TEXT             NOT NULL,
    destination_url  TEXT             NOT NULL,
    resolved_ip      VARCHAR(45)      NULL,
    http_status      SMALLINT UNSIGNED NULL,
    is_ssrf_blocked  TINYINT(1)       NOT NULL DEFAULT 0,
    block_reason     VARCHAR(255)     NULL,
    response_time_ms INT UNSIGNED     NULL,
    created_at       TIMESTAMP        NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_redirect_hops PRIMARY KEY (hop_id),
    CONSTRAINT uq_redirect_hops_scan_num UNIQUE (scan_id, hop_number),
    CONSTRAINT fk_redirect_hops_scan
        FOREIGN KEY (scan_id) REFERENCES scans (scan_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_redirect_hops_num CHECK (hop_number >= 1 AND hop_number <= 5),
    CONSTRAINT chk_redirect_hops_ssrf CHECK (is_ssrf_blocked IN (0, 1)),

    INDEX idx_redirect_hops_scan_id (scan_id),
    INDEX idx_redirect_hops_resolved_ip (resolved_ip)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- 5. rule_hits: Stores each Regex/token/heuristic rule triggered by a scan.
-- Keeps multiple hits normalized instead of stuffing lists into scans.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS rule_hits (
    hit_id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    scan_id             BIGINT UNSIGNED NOT NULL,
    rule_code           VARCHAR(50)     NOT NULL,
    category            ENUM('sqli', 'xss', 'risky_uri', 'heuristic', 'ssrf', 'content', 'other') NOT NULL,
    severity            ENUM('low', 'medium', 'high', 'critical') NOT NULL,
    matched_snippet     VARCHAR(255)    NULL,
    score_contribution  DECIMAL(5, 2)   NOT NULL DEFAULT 0.00,
    triggers_hard_block TINYINT(1)      NOT NULL DEFAULT 0,
    created_at          TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_rule_hits PRIMARY KEY (hit_id),
    CONSTRAINT fk_rule_hits_scan
        FOREIGN KEY (scan_id) REFERENCES scans (scan_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_rule_hits_score CHECK (score_contribution >= 0 AND score_contribution <= 100),
    CONSTRAINT chk_rule_hits_hard_block CHECK (triggers_hard_block IN (0, 1)),

    INDEX idx_rule_hits_scan_id (scan_id),
    INDEX idx_rule_hits_category (category),
    INDEX idx_rule_hits_severity (severity)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- 6. audit_logs: Append-only record of security and admin actions.
-- Never store passwords, tokens, or raw API keys inside details (JSON).
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS audit_logs (
    log_id     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id    INT UNSIGNED    NULL,
    scan_id    BIGINT UNSIGNED NULL,
    action     VARCHAR(100)    NOT NULL,
    actor_ip   VARCHAR(45)     NULL,
    outcome    ENUM('success', 'blocked', 'error') NOT NULL DEFAULT 'success',
    details    JSON            NULL,
    created_at TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_audit_logs PRIMARY KEY (log_id),
    CONSTRAINT fk_audit_logs_user
        FOREIGN KEY (user_id) REFERENCES users (user_id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_audit_logs_scan
        FOREIGN KEY (scan_id) REFERENCES scans (scan_id)
        ON DELETE SET NULL ON UPDATE CASCADE,

    INDEX idx_audit_logs_user_id (user_id),
    INDEX idx_audit_logs_scan_id (scan_id),
    INDEX idx_audit_logs_action (action),
    INDEX idx_audit_logs_created_at (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
