import io
import json
import logging
from types import SimpleNamespace
from unittest.mock import MagicMock

import pytest
from alembic import command
from alembic.config import Config
from sqlalchemy import Column, Integer, MetaData, Table

from app.core.config import SERVICE_ROOT
from app.core.database import build_engine, get_db
from app.core.logging import LOGGER_NAME, SafeFormatter
from app.core.migrations import VERSION_TABLE, include_name, include_object
from app.models import Base

pytestmark = pytest.mark.unit


def test_engine_configuration(settings, monkeypatch):
    create_engine = MagicMock()
    monkeypatch.setattr("app.core.database.create_engine", create_engine)
    build_engine(settings)
    options = create_engine.call_args.kwargs
    assert options["pool_pre_ping"] is True
    assert options["echo"] is False
    assert options["hide_parameters"] is True
    assert options["connect_args"]["connect_timeout"] == 3
    assert "timezone=UTC" in options["connect_args"]["options"]
    assert "statement_timeout=3000" in options["connect_args"]["options"]


def test_database_dependency_closes_session_after_failure():
    factory = MagicMock()
    request = SimpleNamespace(app=SimpleNamespace(state=SimpleNamespace(database=SimpleNamespace(session_factory=factory))))
    dependency = get_db(request)
    assert next(dependency) is factory.return_value.__enter__.return_value
    with pytest.raises(RuntimeError):
        dependency.throw(RuntimeError("request failed"))
    factory.return_value.__exit__.assert_called_once()


@pytest.mark.parametrize("schema,allowed", [("surveillance", True), ("identity", False), ("public", False), (None, False)])
def test_alembic_excludes_other_schemas(schema, allowed):
    assert include_name(schema, "schema", {}) is allowed
    assert include_name("example", "table", {"schema_name": schema}) is allowed
    table = Table("example", MetaData(), Column("id", Integer), schema=schema)
    assert include_object(table, "example", "table", True, None) is allowed
    assert include_object(table.c.id, "id", "column", False, None) is allowed


def test_alembic_has_independent_version_table():
    assert Base.metadata.schema == "surveillance"
    assert include_name(VERSION_TABLE, "table", {"schema_name": "surveillance"}) is False


def test_alembic_offline_contains_only_surveillance_ddl(settings, monkeypatch):
    monkeypatch.setenv("SURVEILLANCE_DATABASE_URL", settings.surveillance_database_url.get_secret_value())
    monkeypatch.setenv("JWT_PUBLIC_KEY_PATH", str(settings.jwt_public_key_path))
    buffer = io.StringIO()
    config = Config(str(SERVICE_ROOT / "alembic.ini"), output_buffer=buffer)
    command.upgrade(config, "head", sql=True)
    sql = buffer.getvalue()
    assert "surveillance.alembic_version_surveillance" in sql
    assert "0001_service_bootstrap" in sql
    assert "REFERENCES identity." in sql
    assert "CREATE TABLE identity." not in sql
    assert "ALTER TABLE identity." not in sql
    assert "DROP TABLE identity." not in sql
    assert "CREATE SCHEMA" not in sql
    assert "test_placeholder" not in sql


def test_logging_does_not_format_sensitive_arguments_or_exceptions():
    formatter = SafeFormatter()
    record = logging.LogRecord("uvicorn.error", logging.ERROR, "", 0, "token=%s", ("sensitive-marker",), (RuntimeError, RuntimeError("sensitive-marker"), None))
    output = formatter.format(record)
    assert "sensitive-marker" not in output
    assert json.loads(output)["timestamp"].endswith("Z")
    record = logging.LogRecord(LOGGER_NAME, logging.WARNING, "", 0, "database_unavailable", (), None)
    assert json.loads(formatter.format(record))["event"] == "database_unavailable"
