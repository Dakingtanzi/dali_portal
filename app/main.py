"""
大力门户 FastAPI 入口。

Day 1 阶段:只暴露 /health,确保 Railway 能起来 + 浏览器能访问到。
后续 Day 2-5 逐步挂上 /login /dashboard /api/auth/* /api/keys/* /api/deduct 等路由。
"""
from fastapi import FastAPI
from fastapi.responses import JSONResponse

from app.config import settings

app = FastAPI(
    title="大力门户 (Dali Portal)",
    version="0.1.0",
    description="用户身份门户 + Storyclaw 积分扣费代理",
)


@app.get("/health")
def health():
    """部署存活检测。Railway / 浏览器都能访问。"""
    return JSONResponse({
        "status":  "ok",
        "service": "dali-portal",
        "version": app.version,
        "env_check": {
            "supabase_url_set":      bool(settings.supabase_url),
            "supabase_key_set":      bool(settings.supabase_service_key),
            "resend_key_set":        bool(settings.resend_api_key),
            "storyclaw_api_base_set": bool(settings.storyclaw_api_base),
            "secret_key_set":        settings.secret_key != "dev-only-please-set-in-prod",
        },
    })


@app.get("/")
def landing():
    """暂时给个占位首页,Day 2 之后替换成真正的 landing.html。"""
    return JSONResponse({
        "service": "dali-portal",
        "message": "大力门户 V1 · 开发中。",
        "docs":    "/docs",
    })
