# 大力门户 · 项目计划

> 给"大力出视频"做的用户身份门户 + 积分扣费代理服务
> 创建日期: 2026-05-14
> 项目目录: `/Volumes/PT/dali_portal/`

---

## 〇、一句话定义

**一个轻量级网站,负责"用户身份核验 + 把扣费请求转发给 Storyclaw"**。
不收钱、不存余额、不管业务,纯粹是 storyclaw-video-cut 和 Storyclaw 之间的身份桥梁。

---

## 一、项目目标

### 解决什么问题
storyclaw-video-cut 后端不知道每次 Agent 调用过来的"是谁",
所以无法精确扣每个用户的 Storyclaw 积分。

### 怎么解决
1. 用户在大力门户注册(邮箱 OTP)
2. 拿到 API Key,复制粘贴给 Storyclaw Agent
3. Agent 每次调 storyclaw-video-cut 后端时把 API Key 带上
4. 后端调大力门户的 `/api/deduct` 接口
5. 大力门户用 API Key 反查邮箱 → 转发给 Storyclaw 扣费
6. 扣费成功才让 worker 跑视频生成

### 不解决什么
- ❌ 不做充值(用户的积分余额在 Storyclaw 那边)
- ❌ 不接 Stripe / 支付宝
- ❌ 不维护自己的余额账本

---

## 二、技术栈

| 层 | 选择 | 理由 |
|---|---|---|
| 后端框架 | FastAPI | 跟现有 storyclaw_video_cut 同栈 |
| 模板引擎 | Jinja2 | 服务端渲染 HTML,简单稳定 |
| 数据库 | Supabase Postgres | 复用现有项目,只新建 4 张表 |
| 邮件 | Resend | 免费档 3000 封/月 |
| 部署 | Railway | 跟 storyclaw_video_cut 同 project 加第 3 服务 |
| 鉴权 | 自签 JWT + httpOnly cookie | 不依赖外部 auth 服务 |
| Python 版本 | 3.11+ | 同现有项目 |

---

## 三、数据库 schema(在 Supabase 同项目新增 4 张表)

```sql
-- 1. 用户表
CREATE TABLE credit_users (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email         TEXT UNIQUE NOT NULL,
    created_at    TIMESTAMPTZ DEFAULT NOW(),
    last_login_at TIMESTAMPTZ
);

-- 2. API Key 表(一个用户可以有多个 key,通常 1 个)
CREATE TABLE credit_api_keys (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id      UUID NOT NULL REFERENCES credit_users(id) ON DELETE CASCADE,
    key_hash     TEXT NOT NULL UNIQUE,    -- 存 sha256,不存原始
    key_prefix   TEXT NOT NULL,           -- 显示给用户的前 12 位,如 "dali_a1b2c3d4"
    label        TEXT,
    created_at   TIMESTAMPTZ DEFAULT NOW(),
    last_used_at TIMESTAMPTZ,
    revoked_at   TIMESTAMPTZ
);
CREATE INDEX idx_credit_api_keys_user_id ON credit_api_keys(user_id);
CREATE INDEX idx_credit_api_keys_hash    ON credit_api_keys(key_hash) WHERE revoked_at IS NULL;

-- 3. 扣费日志
CREATE TABLE credit_deduction_log (
    id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id           UUID NOT NULL REFERENCES credit_users(id),
    api_key_prefix    TEXT NOT NULL,
    amount            INTEGER NOT NULL,
    storyclaw_txn_id  TEXT,
    status            TEXT NOT NULL,   -- 'success' | 'insufficient' | 'user_not_found' | 'storyclaw_error'
    request_payload   JSONB,
    response_payload  JSONB,
    job_id            TEXT,            -- 对应 storyclaw_video_cut 的 jobs.id,便于对账
    created_at        TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_credit_log_user      ON credit_deduction_log(user_id, created_at DESC);
CREATE INDEX idx_credit_log_status    ON credit_deduction_log(status, created_at DESC);

-- 4. OTP 验证码(6 位数字,5 分钟有效)
CREATE TABLE credit_otp_codes (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email       TEXT NOT NULL,
    code_hash   TEXT NOT NULL,
    expires_at  TIMESTAMPTZ NOT NULL,
    consumed_at TIMESTAMPTZ,
    created_at  TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_credit_otp_email ON credit_otp_codes(email, created_at DESC);

-- 触发器:auto-update last_used_at on api_keys 暂不做,业务层每次 deduct 时手动 UPDATE
```

---

## 四、文件结构

```
dali_portal/
├── README.md
├── Procfile                  # web: uvicorn app.main:app --host 0.0.0.0 --port $PORT
├── Dockerfile
├── requirements.txt
├── .env.example
├── .gitignore
├── docs/
│   └── PLAN.md               # 本文档
├── app/
│   ├── __init__.py
│   ├── main.py               # FastAPI 入口
│   ├── config.py             # 读 .env
│   ├── db.py                 # Supabase 客户端 + CRUD
│   ├── auth.py               # OTP 生成 + 验证 + cookie session
│   ├── api_keys.py           # 生成/验证 API key
│   ├── storyclaw.py          # 调 Storyclaw 扣费 API(等文档)
│   ├── mailer.py             # 发送 OTP 邮件(Resend)
│   ├── routes/
│   │   ├── __init__.py
│   │   ├── pages.py          # 网页路由(GET /, /login, /dashboard)
│   │   ├── auth_api.py       # POST /api/auth/send-otp, /verify-otp, /logout
│   │   ├── keys_api.py       # POST /api/keys/generate, /revoke
│   │   └── deduct_api.py     # POST /api/deduct
│   └── templates/
│       ├── base.html
│       ├── landing.html
│       ├── login.html
│       └── dashboard.html
└── supabase/
    └── migration_creditgate_schema.sql
```

---

## 五、5 天工作日拆解

### Day 1 · 项目脚手架 + 数据库 + 部署 hello world
- [ ] 创建项目目录 + git init ✅(已完成)
- [ ] requirements.txt + Procfile + Dockerfile + .env.example
- [ ] FastAPI 最小 hello world(GET /health)
- [ ] Supabase schema migration 写好
- [ ] Railway 加新服务,部署成功
- **DoD**: 浏览器访问 `https://dali-portal-production.up.railway.app/health` 返回 ok

### Day 2 · 邮箱 OTP 登录
- [ ] Resend 集成
- [ ] OTP 生成(6 位数字)+ 入库 + 邮件发送
- [ ] POST /api/auth/send-otp
- [ ] POST /api/auth/verify-otp
- [ ] 验证成功后种 cookie session(JWT)
- [ ] /login HTML 页面(双步:输邮箱 → 输验证码)
- **DoD**: 真发邮件 → 真收到 → 填验证码 → 跳到 dashboard

### Day 3 · API Key 管理 + dashboard
- [ ] API Key 生成(`secrets.token_urlsafe(24)` + sha256 入库)
- [ ] POST /api/keys/generate
- [ ] POST /api/keys/revoke
- [ ] /dashboard HTML 页面(显示 key + 复制按钮 + 重置按钮)
- **DoD**: 用户能生成 key,看到 key(只显示一次),复制,重置

### Day 4 · /api/deduct 端点 + 扣费历史
- [ ] Storyclaw API 客户端封装(没文档先 mock)
- [ ] POST /api/deduct 实现:
   - API Key 验证(查 hash)
   - 反查 user_id + email
   - 调 Storyclaw API(或 mock)
   - 落 deduction_log
   - 返回结果
- [ ] Dashboard 加扣费历史列表
- **DoD**: `curl -X POST /api/deduct -d '{"api_key":"...", "amount":200}'` 收到合理响应

### Day 5 · 接入 storyclaw-video-cut 后端 + 联调上线
- [ ] 改 storyclaw_video_cut 的 /confirm-payment:
   - 调 dali_portal 的 /api/deduct
   - 成功才推进 status
- [ ] E2E 测试:用户在 Agent 填问卷 → 视频生成 → 扣 200 积分
- [ ] dali_portal 上线 Railway
- [ ] 文档:README + .env.example 完整
- **DoD**: 全链路跑通,一条视频会真扣 Storyclaw 200 积分(等文档时用 mock 验证)

---

## 六、外部依赖(你要做的事)

| 事 | 何时 | 耗时 | 说明 |
|---|---|---|---|
| 注册 [Resend](https://resend.com) | Day 2 之前 | 5 分钟 | 拿 API Key 给我填 .env |
| Resend 域名验证(可选,先用默认) | 上线前 | 10 分钟 + DNS 等待 | 不验证只能发到 onresend.dev 测试地址 |
| Railway 加第 3 服务 | Day 1 | 5 分钟 | 跟 storyclaw_video_cut 同 project |
| 想个域名 | 上线前 | 任意 | 不想买也行,先用 `dali-portal-production.up.railway.app` |
| Storyclaw 扣费 API 文档 | Day 5 之前给我 | 你那边推 | 没拿到 Day 4 我用 mock 完成 |

---

## 七、Storyclaw 文档没到也能干啥

**关键设计:Storyclaw 调用被隔离在单个 storyclaw.py 文件,可以随时换实现。**

- Day 1, 2, 3 完全不需要 Storyclaw 文档(身份/Key/UI 都跟 Storyclaw 无关)
- Day 4 用 mock 实现 Storyclaw 调用(假装永远 success,balance_after=999):
  ```python
  def deduct(email: str, amount: int) -> dict:
      # TODO: replace with real Storyclaw API call once docs arrive
      return {"success": True, "balance_after": 999, "txn_id": "mock_txn_xxx"}
  ```
- 拿到文档后,只需改这一个函数,**不动其他任何代码**

**结论:就算文档拖到最后才到,工期也不受影响。**

---

## 八、上线 checklist

- [ ] 4 张 credit_* 表 Supabase 跑过 migration
- [ ] Resend 域名验证完成(或用默认测试地址)
- [ ] Railway 新服务部署成功 + .env 全配齐
- [ ] /health 端点返回 ok
- [ ] 真实邮箱能收到 OTP 邮件
- [ ] 创建 API key 后能在 storyclaw-video-cut 后端调用成功
- [ ] 一条 E2E 视频跑通 + 扣费记录可见

---

## 九、命名 / 品牌约定

- 项目名: `dali_portal`(大力门户)
- API Key 前缀: `dali_`(如 `dali_a1b2c3d4e5f6...`)
- 邮件发件人: `noreply@<你的域名>` 或 `onresend@onresend.dev`(测试用)
- Cookie 名: `dali_session`
- 域名: 暂用 Railway 默认,后期可买

---

## 十、风险 / 已知坑

1. **Resend 免费档限制**:每天最多 100 封邮件,每月 3000 封。如果用户量超过这个,要升级或换 SendGrid。
2. **OTP 暴破**:5 分钟内最多重试 5 次(代码层做),否则容易被刷。
3. **API Key 泄露**:用户复制时被截屏 / 工作区被入侵,key 泄露后只能让用户重置。不做"双因素"等增强,V1 接受这个风险。
4. **Storyclaw API 改 / 挂**:V1 完全依赖 Storyclaw,他们改 API 我们跟着崩。V2 可加"自有积分池"作为备份。
