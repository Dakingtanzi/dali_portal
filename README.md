# 大力门户 (dali_portal)

> 给"大力出视频"做的用户身份门户 + 积分扣费代理服务

## 是什么

一个轻量级 FastAPI 网站,负责:
1. 用户用邮箱 OTP 注册登录
2. 颁发 API Key 给每个用户
3. 提供 `/api/deduct` 端点 —— 收到扣费请求 → 用 API Key 反查邮箱 → 转发给 Storyclaw 扣费 API → 返回结果

不收钱、不存余额、不做业务,纯粹是 storyclaw-video-cut 和 Storyclaw 之间的身份桥梁。

完整设计见 [docs/PLAN.md](docs/PLAN.md)。

## 本地运行

```bash
git clone <this repo>
cd dali_portal

# 装依赖
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

# 配 env
cp .env.example .env
# 编辑 .env 填上 SUPABASE_* / RESEND_API_KEY / SECRET_KEY 等

# 跑起来
uvicorn app.main:app --reload --port 8080
```

访问 http://localhost:8080/health 应返回 `{"status":"ok"}`。

## 部署

Railway 自动从 GitHub `main` 分支拉代码部署。
Procfile 已配好,推 main 即可自动重新部署。

## 数据库

复用 storyclaw_video_cut 同一个 Supabase 项目。
4 张新表:`credit_users` / `credit_api_keys` / `credit_deduction_log` / `credit_otp_codes`。
迁移脚本:`supabase/migration_creditgate_schema.sql`(在 Supabase SQL Editor 执行一次)。
