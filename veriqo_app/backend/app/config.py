import os
from datetime import timedelta


class BaseConfig:
    SECRET_KEY = os.getenv(
        "SECRET_KEY", "veriqo-dev-secret-key-minimum-32-bytes-change-in-prod"
    )
    JWT_SECRET_KEY = os.getenv(
        "JWT_SECRET_KEY", "veriqo-dev-jwt-secret-key-minimum-32-bytes-change-in-prod"
    )
    JWT_ACCESS_TOKEN_EXPIRES = timedelta(
        hours=int(os.getenv("JWT_ACCESS_TOKEN_EXPIRES_HOURS", "24"))
    )
    SQLALCHEMY_TRACK_MODIFICATIONS = False
    SQLALCHEMY_ENGINE_OPTIONS = {
        "pool_pre_ping": True,
        "pool_recycle": 280,
    }
    CORS_ORIGINS = os.getenv("CORS_ORIGINS", "*")
    ALLOW_DEV_PASSWORD_RESET = (
        os.getenv("ALLOW_DEV_PASSWORD_RESET", "true").lower() == "true"
    )
    JSON_SORT_KEYS = False


class DevelopmentConfig(BaseConfig):
    DEBUG = True
    SQLALCHEMY_DATABASE_URI = os.getenv(
        "DATABASE_URL",
        "sqlite:///veriqo_dev.db",
    )


class TestingConfig(BaseConfig):
    TESTING = True
    DEBUG = False
    SQLALCHEMY_DATABASE_URI = "sqlite:///:memory:"
    SQLALCHEMY_ENGINE_OPTIONS = {}
    ALLOW_DEV_PASSWORD_RESET = True


class ProductionConfig(BaseConfig):
    DEBUG = False
    ALLOW_DEV_PASSWORD_RESET = False
    SQLALCHEMY_DATABASE_URI = os.getenv("DATABASE_URL", "")


CONFIG_MAP = {
    "development": DevelopmentConfig,
    "testing": TestingConfig,
    "production": ProductionConfig,
}
