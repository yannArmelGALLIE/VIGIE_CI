import pytest
from pydantic import ValidationError

from app.core.config import Settings

pytestmark = pytest.mark.unit


def test_contract_defaults(settings):
    assert settings.surveillance_port == 8002
    assert settings.api_prefix == "/api/v1"
    assert settings.app_timezone == "UTC"
    assert settings.jwt_algorithm == "RS256"
    assert settings.jwt_issuer == "vigie-ci-auth"
    assert settings.jwt_audience == "vigie-ci-api"
    assert settings.access_token_expire_minutes == 60
    assert settings.jwt_leeway_seconds <= 30
    assert settings.cors_origins == ["http://localhost:3000"]
    assert "test_placeholder" not in repr(settings)


def test_dotenv_and_environment_precedence(tmp_path, public_key_path, monkeypatch):
    env_file = tmp_path / ".env"
    env_file.write_text(
        'SURVEILLANCE_DATABASE_URL=postgresql+psycopg://user:placeholder@localhost/vigie_ci_test\n'
        f'JWT_PUBLIC_KEY_PATH={public_key_path.as_posix()}\n'
        'SURVEILLANCE_PORT=8003\n'
        'CORS_ORIGINS=["https://frontend.example.test"]\n',
        encoding="utf-8",
    )
    monkeypatch.setenv("SURVEILLANCE_PORT", "8002")
    config = Settings(_env_file=env_file)
    assert config.surveillance_port == 8002
    assert config.cors_origins == ["https://frontend.example.test"]


@pytest.mark.parametrize("name,value", [
    ("jwt_algorithm", "HS256"), ("jwt_algorithm", "none"),
    ("jwt_issuer", "another-issuer"), ("jwt_audience", "another-audience"),
    ("app_timezone", "Europe/Paris"), ("api_prefix", "/other"),
    ("access_token_expire_minutes", 120), ("jwt_leeway_seconds", 31),
    ("surveillance_port", 0), ("surveillance_database_url", "sqlite:///test.db"),
    ("cors_origins", ["*"]), ("cors_origins", ["https://frontend.test/path"]),
    ("cors_origins", ["https://user:password@frontend.test"]),
    ("cors_origins", ["https://frontend.test:invalid"]),
])
def test_incompatible_settings_are_rejected(settings, name, value):
    values = settings.model_dump()
    values[name] = value
    with pytest.raises(ValidationError):
        Settings(_env_file=None, **values)


def test_database_url_is_required(public_key_path):
    with pytest.raises(ValidationError):
        Settings(_env_file=None, jwt_public_key_path=public_key_path)


def test_database_validation_does_not_expose_credentials(settings):
    values = settings.model_dump()
    values["surveillance_database_url"] = "invalid://user:sensitive-marker@host/db"
    with pytest.raises(ValidationError) as error:
        Settings(_env_file=None, **values)
    assert "sensitive-marker" not in str(error.value)


def test_public_key_is_required_and_validated(settings, tmp_path):
    values = settings.model_dump()
    values["jwt_public_key_path"] = tmp_path / "missing.pem"
    with pytest.raises(ValidationError):
        Settings(_env_file=None, **values)
    values["jwt_public_key_path"].write_text("not-a-public-key", encoding="utf-8")
    with pytest.raises(ValidationError):
        Settings(_env_file=None, **values)


def test_private_and_non_rsa_keys_are_rejected(settings, tmp_path):
    from cryptography.hazmat.primitives import serialization
    from cryptography.hazmat.primitives.asymmetric import ec, rsa

    key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    values = settings.model_dump()
    values["jwt_public_key_path"] = tmp_path / "invalid.pem"
    for data in (
        key.private_bytes(serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8, serialization.NoEncryption()),
        ec.generate_private_key(ec.SECP256R1()).public_key().public_bytes(serialization.Encoding.PEM, serialization.PublicFormat.SubjectPublicKeyInfo),
    ):
        values["jwt_public_key_path"].write_bytes(data)
        with pytest.raises(ValidationError):
            Settings(_env_file=None, **values)
