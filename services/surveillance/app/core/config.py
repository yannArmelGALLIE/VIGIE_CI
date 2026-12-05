from datetime import date
from pathlib import Path
from typing import Literal
from urllib.parse import urlsplit

from cryptography.hazmat.primitives.serialization import load_pem_public_key
from cryptography.hazmat.primitives.asymmetric.rsa import RSAPublicKey
from pydantic import Field, SecretStr, field_validator, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict
from sqlalchemy.engine import make_url
from sqlalchemy.exc import ArgumentError

SERVICE_ROOT = Path(__file__).resolve().parents[2]


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=SERVICE_ROOT / ".env",
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
        hide_input_in_errors=True,
    )

    app_env: Literal["development", "test", "production"] = "development"
    app_timezone: Literal["UTC"] = "UTC"
    api_prefix: Literal["/api/v1"] = "/api/v1"
    surveillance_host: str = "127.0.0.1"
    surveillance_port: int = Field(default=8002, ge=1, le=65535)
    surveillance_database_url: SecretStr
    db_connect_timeout: int = Field(default=3, ge=2, le=30)
    db_pool_timeout: int = Field(default=3, ge=1, le=30)
    db_statement_timeout_ms: int = Field(default=3000, ge=100, le=30000)
    cors_origins: list[str] = Field(default_factory=lambda: ["http://localhost:3000"])
    cors_allow_credentials: bool = False
    jwt_algorithm: Literal["RS256"] = "RS256"
    jwt_issuer: Literal["vigie-ci-auth"] = "vigie-ci-auth"
    jwt_audience: Literal["vigie-ci-api"] = "vigie-ci-api"
    access_token_expire_minutes: int = Field(default=60, ge=60, le=60)
    jwt_leeway_seconds: int = Field(default=0, ge=0, le=30)
    detection_auto_enabled: bool = False
    detection_poll_seconds: int = Field(default=60, ge=1, le=300)
    detection_demo_as_of: date | None = None
    detection_demo_acknowledged: bool = False

    @model_validator(mode="after")
    def demo_is_explicit(self):
        if self.detection_demo_as_of is not None:
            name = make_url(self.surveillance_database_url.get_secret_value()).database or ''
            if (self.app_env == 'production' or not self.detection_demo_acknowledged
                    or not name.endswith(('_demo', '_test'))):
                raise ValueError('Simulation réservée aux bases _demo/_test, explicitement reconnue et hors production.')
        return self

    orientation_rules_path: Path = SERVICE_ROOT / "config/orientation.json"
    jwt_public_key_path: Path

    @field_validator("surveillance_database_url")
    @classmethod
    def validate_database_url(cls, value: SecretStr) -> SecretStr:
        try:
            url = make_url(value.get_secret_value())
            valid = url.drivername == "postgresql+psycopg" and bool(url.database)
        except (ArgumentError, ValueError):
            valid = False
        if not valid:
            raise ValueError("Une URL PostgreSQL utilisant psycopg 3 est requise.")
        return value

    @field_validator("cors_origins")
    @classmethod
    def validate_origins(cls, origins: list[str]) -> list[str]:
        normalized = []
        for origin in origins:
            try:
                parsed = urlsplit(origin)
                valid = (
                    parsed.scheme in {"http", "https"}
                    and bool(parsed.hostname)
                    and parsed.username is None
                    and parsed.password is None
                    and parsed.path in {"", "/"}
                    and not parsed.query
                    and not parsed.fragment
                    and "*" not in origin
                    and not any(character.isspace() for character in origin)
                )
                _ = parsed.port
            except ValueError:
                valid = False
            if not valid:
                raise ValueError("Chaque origine CORS doit être une origine HTTP(S) explicite.")
            normalized.append(origin.rstrip("/"))
        return list(dict.fromkeys(normalized))

    @field_validator("jwt_public_key_path")
    @classmethod
    def validate_public_key(cls, value: Path) -> Path:
        path = value if value.is_absolute() else SERVICE_ROOT / value
        try:
            key = load_pem_public_key(path.read_bytes())
        except (OSError, ValueError, TypeError):
            raise ValueError("Une clé publique RSA PEM lisible est requise.") from None
        if not isinstance(key, RSAPublicKey) or key.key_size < 2048:
            raise ValueError("Une clé publique RSA de 2048 bits minimum est requise.")
        return path.resolve()
