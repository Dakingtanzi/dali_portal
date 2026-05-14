-- 大力门户 · 数据库 schema
-- 在 Supabase(复用 storyclaw_video_cut 同一个项目)的 SQL Editor 执行一次

-- ============================================================
-- 1. 用户表
-- ============================================================
CREATE TABLE IF NOT EXISTS credit_users (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email         TEXT UNIQUE NOT NULL,
    created_at    TIMESTAMPTZ DEFAULT NOW(),
    last_login_at TIMESTAMPTZ
);

-- ============================================================
-- 2. API Key 表(一个用户可以有多个 key,通常 1 个)
--    key_hash 存 sha256,不存原始 key
--    key_prefix 给用户看(如 "dali_a1b2c3d4")便于识别多 key
-- ============================================================
CREATE TABLE IF NOT EXISTS credit_api_keys (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id      UUID NOT NULL REFERENCES credit_users(id) ON DELETE CASCADE,
    key_hash     TEXT NOT NULL UNIQUE,
    key_prefix   TEXT NOT NULL,
    label        TEXT,
    created_at   TIMESTAMPTZ DEFAULT NOW(),
    last_used_at TIMESTAMPTZ,
    revoked_at   TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS idx_credit_api_keys_user_id ON credit_api_keys(user_id);
CREATE INDEX IF NOT EXISTS idx_credit_api_keys_hash    ON credit_api_keys(key_hash)
    WHERE revoked_at IS NULL;

-- ============================================================
-- 3. 扣费日志
-- ============================================================
CREATE TABLE IF NOT EXISTS credit_deduction_log (
    id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id           UUID NOT NULL REFERENCES credit_users(id),
    api_key_prefix    TEXT NOT NULL,
    amount            INTEGER NOT NULL,
    storyclaw_txn_id  TEXT,
    status            TEXT NOT NULL,
    request_payload   JSONB,
    response_payload  JSONB,
    job_id            TEXT,
    created_at        TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_credit_log_user   ON credit_deduction_log(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_credit_log_status ON credit_deduction_log(status, created_at DESC);

-- ============================================================
-- 4. OTP 验证码(6 位数字,默认 5 分钟有效)
-- ============================================================
CREATE TABLE IF NOT EXISTS credit_otp_codes (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email       TEXT NOT NULL,
    code_hash   TEXT NOT NULL,
    expires_at  TIMESTAMPTZ NOT NULL,
    consumed_at TIMESTAMPTZ,
    created_at  TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_credit_otp_email ON credit_otp_codes(email, created_at DESC);
