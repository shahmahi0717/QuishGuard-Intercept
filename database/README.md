# Database Setup Guide — QuishGuard Intercept (`SUB-0160`)

**Owner:** Patel Tanay Manish (`25DCE090`) — System Architect & Security Lead  
**Engine:** MySQL 8.0+ (`InnoDB`, `utf8mb4`)

## Files in this folder

| File | Purpose |
|---|---|
| `schema.sql` | Creates the `quishguard_intercept` database and all 6 normalized (3NF) tables with primary keys, foreign keys, check constraints, and indexes. |
| `seed.sql` | Inserts safe sample data for local development and verification. |

For the ER diagram, column dictionary, foreign-key rules, and 3NF justification, see [`docs/DATABASE_DESIGN.md`](../docs/DATABASE_DESIGN.md).

## How to run `schema.sql` (MySQL CLI)

### Windows PowerShell / CMD
```powershell
mysql -u root -p < database/schema.sql
mysql -u root -p < database/seed.sql
```

### Using MySQL Workbench
1. Open MySQL Workbench and connect to your local MySQL 8.0+ server.
2. Click **File -> Open SQL Script...** and select `database/schema.sql`.
3. Click the lightning bolt icon (**Execute**) to create the database and tables.
4. Optionally open and execute `database/seed.sql` to add sample test rows.

## Verification queries

Run these after importing `schema.sql` to confirm all 6 tables and foreign keys exist:

```sql
USE quishguard_intercept;

-- 1. Confirm all 6 tables exist
SHOW TABLES;

-- 2. Inspect column types and keys for each table
DESCRIBE users;
DESCRIBE ml_models;
DESCRIBE scans;
DESCRIBE redirect_hops;
DESCRIBE rule_hits;
DESCRIBE audit_logs;

-- 3. Confirm all 6 foreign-key relationships
SELECT
    TABLE_NAME,
    COLUMN_NAME,
    CONSTRAINT_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'quishguard_intercept'
  AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME, COLUMN_NAME;
```

Expected table list (`6` tables):
`audit_logs`, `ml_models`, `redirect_hops`, `rule_hits`, `scans`, `users`.

## Suggested `.env` variables for Phase 2/3 backend integration

When the Flask backend connects to MySQL, add these placeholders to `.env.example` (never commit real passwords):

```env
DB_HOST=127.0.0.1
DB_PORT=3306
DB_NAME=quishguard_intercept
DB_USER=quishguard_app
DB_PASSWORD=replace_with_local_db_password
```

## Security reminder (OWASP Top 10:2025)

- Always use **parameterized queries** (prepared statements) in Python so user input can never alter SQL (`A05:2025 Injection`).
- Never store plain-text passwords in `users.password_hash`.
- Never log secrets, API keys, or session tokens inside `audit_logs.details`.
