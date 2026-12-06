import os

import pytest
from alembic import command
from alembic.config import Config
from fastapi.testclient import TestClient
from sqlalchemy import inspect, text

from app.core.config import SERVICE_ROOT, Settings
from app.core.database import build_engine
from app.main import create_app

pytestmark = pytest.mark.integration


def test_real_postgresql_health_and_utc(integration_settings):
    application = create_app(integration_settings)
    with TestClient(application) as client:
        assert client.get("/health").status_code == 200
        with application.state.database.engine.connect() as connection:
            assert connection.execute(text("SHOW TIMEZONE")).scalar_one() == "UTC"


def test_application_startup_does_not_change_database(integration_settings):
    engine = build_engine(integration_settings)
    try:
        before = inspect(engine).get_table_names(schema="surveillance")
        with TestClient(create_app(integration_settings)) as client:
            assert client.get("/openapi.json").status_code == 200
        assert inspect(engine).get_table_names(schema="surveillance") == before
    finally:
        engine.dispose()


def test_migrations_touch_only_surveillance(integration_settings, monkeypatch):
    monkeypatch.setenv("SURVEILLANCE_DATABASE_URL", integration_settings.surveillance_database_url.get_secret_value())
    monkeypatch.setenv("JWT_PUBLIC_KEY_PATH", str(integration_settings.jwt_public_key_path))
    engine = build_engine(integration_settings)
    inventory = text("SELECT table_schema, table_name, column_name, data_type FROM information_schema.columns WHERE table_schema NOT IN ('surveillance', 'information_schema', 'pg_catalog') ORDER BY 1, 2, 3")
    try:
        with engine.connect() as connection:
            before = connection.execute(inventory).all()
        config = Config(str(SERVICE_ROOT / "alembic.ini"))
        command.upgrade(config, "head")
        command.upgrade(config, "head")
        with engine.connect() as connection:
            assert connection.execute(inventory).all() == before
            assert connection.execute(text("SELECT version_num FROM surveillance.alembic_version_surveillance")).scalar_one() == "0002_surveillance_data"
        assert len(inspect(engine).get_table_names(schema="surveillance")) == 8
    finally:
        engine.dispose()
