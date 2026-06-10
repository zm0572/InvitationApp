from pydantic_settings import BaseSettings, SettingsConfigDict
from typing import List


class settings(BaseSettings):
    DEBUG: bool = False
    ALLOWED_HOSTS: List[str] = ["*"]
    APP_NAME: str = "InvitationApp"
    ENV: str = "Development"
    VERSION: str = "0.1.0"
    DATABASE_URL: str

    SECRET_KEY: str
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60

    model_config = SettingsConfigDict(
        env_file=".env", env_file_encoding="utf-8", case_sensitive=False, extra="allow"
    )


settings = settings()
