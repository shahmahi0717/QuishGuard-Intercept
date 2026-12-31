# QuishGuard Intercept (`SUB-0160`) — Database Design & ER Diagram

**Owner:** Patel Tanay Manish (`25DCE090`) — System Architect & Security Lead  
**Phase:** Phase 1 — Foundation Setup  
**DBMS:** MySQL 8.0+ (`InnoDB`, `utf8mb4_unicode_ci`)  
**SQL Script:** [`database/schema.sql`](../database/schema.sql)  
**Seed Script:** [`database/seed.sql`](../database/seed.sql)

---

## 1. Entity-Relationship (ER) Diagram

```mermaid
erDiagram
    USERS ||--o{ SCANS : "submits"
    USERS ||--o{ AUDIT_LOGS : "triggers"
    ML_MODELS ||--o{ SCANS : "scores"
    SCANS ||--o{ REDIRECT_HOPS : "traces (max 5)"
    SCANS ||--o{ RULE_HITS : "triggers"
    SCANS ||--o{ AUDIT_LOGS : "logs"

    USERS {
        INT_UNSIGNED user_id PK
        VARCHAR_100 full_name
        VARCHAR_150 email UK
        VARCHAR_255 password_hash
        ENUM role
        TINYINT_1 is_active
        TIMESTAMP created_at
        TIMESTAMP updated_at
    }

    ML_MODELS {
        INT_UNSIGNED model_id PK
        VARCHAR_100 model_name UK
        ENUM algorithm
        VARCHAR_30 version UK
        VARCHAR_255 artifact_path
        DECIMAL_5_4 accuracy
        DECIMAL_5_4 precision_score
        DECIMAL_5_4 recall_score
        DECIMAL_5_4 f1_score
        VARCHAR_150 dataset_name
        TINYINT_1 is_active
        TIMESTAMP trained_at
        TIMESTAMP created_at
    }

    SCANS {
        BIGINT_UNSIGNED scan_id PK
        INT_UNSIGNED user_id FK
        INT_UNSIGNED model_id FK
        ENUM input_type
        VARCHAR_255 qr_image_ref
        TEXT raw_payload
        TEXT canonical_url
        VARCHAR_20 url_scheme
        VARCHAR_255 domain
        DECIMAL_6_4 shannon_entropy
        TINYINT_UNSIGNED encoding_depth
        TINYINT_UNSIGNED hop_count
        TEXT final_url
        DECIMAL_5_2 payload_rule_score
        DECIMAL_5_2 ml_score
        DECIMAL_5_2 context_score
        DECIMAL_5_2 total_risk_score
        ENUM verdict
        TINYINT_1 hard_block_triggered
        TEXT explanation
        INT_UNSIGNED scan_latency_ms
        ENUM status
        TIMESTAMP created_at
    }

    REDIRECT_HOPS {
        BIGINT_UNSIGNED hop_id PK
        BIGINT_UNSIGNED scan_id FK
        TINYINT_UNSIGNED hop_number UK
        TEXT source_url
        TEXT destination_url
        VARCHAR_45 resolved_ip
        SMALLINT_UNSIGNED http_status
        TINYINT_1 is_ssrf_blocked
        VARCHAR_255 block_reason
        INT_UNSIGNED response_time_ms
        TIMESTAMP created_at
    }

    RULE_HITS {
        BIGINT_UNSIGNED hit_id PK
        BIGINT_UNSIGNED scan_id FK
        VARCHAR_50 rule_code
        ENUM category
        ENUM severity
        VARCHAR_255 matched_snippet
        DECIMAL_5_2 score_contribution
        TINYINT_1 triggers_hard_block
        TIMESTAMP created_at
    }

    AUDIT_LOGS {
        BIGINT_UNSIGNED log_id PK
        INT_UNSIGNED user_id FK
        BIGINT_UNSIGNED scan_id FK
        VARCHAR_100 action
        VARCHAR_45 actor_ip
        ENUM outcome
        JSON details
        TIMESTAMP created_at
    }
```

---

## 2. Table Summary (6 Tables)

| # | Table | Plain-Language Purpose | Primary Key | Foreign Keys |
|---|---|---|---|---|
| 1 | `users` | Registered user & admin accounts (salted password hash only). | `user_id` | None |
| 2 | `ml_models` | Metadata & evaluation metrics for trained Scikit-learn models (`Random Forest` / `XGBoost`). | `model_id` | None |
| 3 | `scans` | Core record for every URL or QR code scan, including heuristic fields, weighted scores, and final verdict (`allow`, `warn`, `quarantine`, `block`). | `scan_id` | `user_id` -> `users`, `model_id` -> `ml_models` |
| 4 | `redirect_hops` | Each hop in the SSRF-hardened redirect chain (up to 5 hops per scan). | `hop_id` | `scan_id` -> `scans` |
| 5 | `rule_hits` | Every individual Regex, token, risky-URI, or heuristic rule matched during a scan. | `hit_id` | `scan_id` -> `scans` |
| 6 | `audit_logs` | Append-only trail of security and admin actions (no secrets stored). | `log_id` | `user_id` -> `users`, `scan_id` -> `scans` |

---

## 3. Foreign-Key Relationships & Delete Rules

| Constraint Name | Child Table.Column | Parent Table.Column | Cardinality | On Delete | Why (Plain Language) |
|---|---|---|---|---|---|
| `fk_scans_user` | `scans.user_id` | `users.user_id` | Many-to-One | `SET NULL` | Allows anonymous scans and keeps scan history even if a user account is deleted. |
| `fk_scans_model` | `scans.model_id` | `ml_models.model_id` | Many-to-One | `SET NULL` | Allows rule-only scans before ML is active and keeps old scans if a model record is retired. |
| `fk_redirect_hops_scan` | `redirect_hops.scan_id` | `scans.scan_id` | Many-to-One (max 5) | `CASCADE` | Redirect hops have no meaning without their parent scan, so deleting a scan removes its hops. |
| `fk_rule_hits_scan` | `rule_hits.scan_id` | `scans.scan_id` | Many-to-One | `CASCADE` | Rule matches belong exclusively to one scan and are deleted with it. |
| `fk_audit_logs_user` | `audit_logs.user_id` | `users.user_id` | Many-to-One | `SET NULL` | Preserves security audit logs even if an account is later removed. |
| `fk_audit_logs_scan` | `audit_logs.scan_id` | `scans.scan_id` | Many-to-One | `SET NULL` | Preserves audit evidence even if a scan record is purged. |

All foreign keys use `ON UPDATE CASCADE`.

---

## 4. Normalization Justification (3NF)

1. **First Normal Form (1NF — Atomic values, no repeating groups):**
   - Instead of storing a comma-separated list of redirects or rule hits inside `scans`, each redirect step is its own row in `redirect_hops` and each triggered rule is its own row in `rule_hits`.
2. **Second Normal Form (2NF — No partial key dependencies):**
   - Every table uses a single-column surrogate primary key (`user_id`, `model_id`, `scan_id`, `hop_id`, `hit_id`, `log_id`), so no non-key column can depend on only part of a primary key.
   - Composite uniqueness is still enforced where business logic requires it (`users.email`, `(ml_models.model_name, version)`, and `(redirect_hops.scan_id, hop_number)`).
3. **Third Normal Form (3NF — No transitive dependencies):**
   - User profile fields live only in `users` (referenced by `user_id`), not repeated in `scans` or `audit_logs`.
   - ML model accuracy/algorithm/version live only in `ml_models` (referenced by `model_id`), not repeated on every scan row.
   - Each table stores only facts about its own primary key.

---

## 5. Key Security & Risk-Scoring Alignment

- **Risk formula (`0–100`):** `0.40 * payload_rule_score + 0.35 * ml_score + 0.25 * context_score`
  - All three component columns and `total_risk_score` are bounded by `CHECK (... BETWEEN 0 AND 100)`.
  - `hard_block_triggered` records when a confirmed critical SQLi/XSS match overrides the weighted score to `verdict = 'block'`.
- **Zero-exposure QR decoding:** `raw_payload` and `canonical_url` are stored strictly as inactive text (`TEXT`).
- **SSRF tracking:** `redirect_hops.hop_number` is constrained to `1–5`; `resolved_ip` uses `VARCHAR(45)` to store both IPv4 and full IPv6 addresses (including IPv4-mapped IPv6 `::ffff:...`).
- **OWASP Top 10:2025:**
  - `A05:2025 Injection` — Use parameterized queries in Flask for all reads/writes.
  - `A02:2025 / Cryptographic discipline` — `users.password_hash` stores salted hashes only (never plain text).
  - `A09:2025 Security Logging` — `audit_logs` records actor, action, outcome, and safe JSON metadata (no secrets).
