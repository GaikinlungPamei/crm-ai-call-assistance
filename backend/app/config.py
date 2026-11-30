from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    database_url: str = "postgresql+psycopg://crm:crm@localhost:5432/crm"
    redis_url: str = "redis://localhost:6379/0"
    sarvam_api_key: str = ""
    sarvam_org_id: str = ""
    sarvam_workspace_id: str = ""
    sarvam_app_id: str = ""
    sarvam_app_version: int = 1
    sarvam_connection_id: str = ""
    sarvam_agent_phone: str = ""
    webhook_token: str = "change-me"
    sarvam_mock: bool = True  # True = fake calls, no number needed
    max_concurrent_calls: int = 3  # Sarvam pay-as-you-go allows 4
    batch_gap_seconds: float = 2  # pause between calls in a batch
    whatsapp_token: str = ""
    whatsapp_phone_number_id: str = ""
    whatsapp_enabled: bool = False
    whatsapp_template: str = "hello_world"
    whatsapp_template_lang: str = "en_US"
    whatsapp_provider: str = "meta"  # meta or d360
    d360_api_key: str = ""
    d360_template: str = "first_welcome_messsage"  # sandbox name, 3 s's
    d360_template_lang: str = "en"
    public_base_url: str = ""
    admin_email: str = "admin@gravity.local"
    admin_password: str = "change-me"
    secret_key: str = "dev-secret-change-me"
    cors_origins: str = "http://localhost:5173"


settings = Settings()
