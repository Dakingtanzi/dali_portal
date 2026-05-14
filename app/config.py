"""读 .env,所有运行时配置的单一入口。"""
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    # Supabase(开发期允许空,实际调用时才校验)
    supabase_url:         str = ""
    supabase_service_key: str = ""

    # Session
    secret_key: str = "dev-only-please-set-in-prod"

    # Resend
    resend_api_key: str = ""
    mail_from:      str = "onboarding@resend.dev"
    mail_from_name: str = "大力门户"

    # Storyclaw 扣费 API(等他们文档)
    storyclaw_api_base: str = ""
    storyclaw_api_key:  str = ""

    # 业务参数
    otp_ttl_seconds:     int = 300
    session_ttl_seconds: int = 30 * 24 * 3600
    api_key_prefix:      str = "dali_"

    # 部署
    public_base_url: str = "http://localhost:8080"

    class Config:
        env_file = ".env"
        extra    = "ignore"


settings = Settings()
