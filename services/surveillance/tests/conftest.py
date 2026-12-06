from unittest.mock import MagicMock

import pytest
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.main import create_app


@pytest.fixture(scope="session")
def public_key_path(tmp_path_factory):
    path = tmp_path_factory.mktemp("public-key") / "auth-public.pem"
    # Clé éphémère de test : aucun secret enregistré ni clé de production utilisée.
    private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    path.write_bytes(private_key.public_key().public_bytes(serialization.Encoding.PEM, serialization.PublicFormat.SubjectPublicKeyInfo))
    return path


@pytest.fixture(autouse=True)
def isolate_settings_environment(monkeypatch):
    for name in Settings.model_fields:
        monkeypatch.delenv(name.upper(), raising=False)
        monkeypatch.delenv(name.lower(), raising=False)


@pytest.fixture
def settings(public_key_path):
    return Settings(
        _env_file=None,
        app_env="test",
        surveillance_database_url="postgresql+psycopg://test_user:test_placeholder@127.0.0.1:5432/vigie_ci_test",
        jwt_public_key_path=public_key_path,
    )


@pytest.fixture
def app(settings):
    application = create_app(settings)
    yield application
    application.state.database.engine.dispose()


@pytest.fixture
def mock_db(app):
    session = MagicMock(spec=Session)
    session.execute.return_value.scalar_one.return_value = 1

    def override():
        yield session

    app.dependency_overrides[get_db] = override
    yield session
    app.dependency_overrides.clear()
