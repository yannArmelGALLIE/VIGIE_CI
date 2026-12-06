import json
import sys
from types import SimpleNamespace
from unittest.mock import Mock

import pytest
from pydantic import SecretStr
from sqlalchemy import event
from sqlalchemy.exc import OperationalError, TimeoutError as PoolTimeout

from app.core.database import build_engine
from app.core.database_diagnostics import emit, safe_failure, runtime_info
from scripts import run_orientation_demo as demo

pytestmark = pytest.mark.unit
SECRET = 'DO-NOT-PRINT-password-JWT-private-key'


class DriverError(Exception):
    def __init__(self, message, state=None):
        super().__init__(message + ' ' + SECRET)
        self.sqlstate = state


@pytest.mark.parametrize('state,message,category', [
    ('28P01', 'authentication failed', 'PG_AUTHENTICATION_FAILED'),
    ('28000', 'access rejected', 'PG_AUTHENTICATION_FAILED'),
    ('42501', 'permission denied', 'PG_PERMISSION_DENIED'),
    ('53300', 'connections', 'PG_TOO_MANY_CONNECTIONS'),
    (None, 'remaining connection slots are reserved', 'PG_TOO_MANY_CONNECTIONS'),
    (None, 'Your project has exceeded the compute time quota', 'NEON_QUOTA_EXCEEDED'),
    (None, 'quota exceeded', 'NEON_QUOTA_EXCEEDED'),
    (None, 'root certificate file does not exist', 'TLS_CERTIFICATE_UNAVAILABLE'),
    (None, 'certificate verify failed', 'TLS_CERTIFICATE_INVALID'),
    (None, 'server certificate does not match host', 'TLS_CERTIFICATE_INVALID'),
    (None, 'could not translate host name', 'DNS_RESOLUTION_FAILED'),
    (None, 'getaddrinfo failed', 'DNS_RESOLUTION_FAILED'),
    (None, 'connection timeout expired', 'CONNECTION_TIMEOUT'),
    ('57014', 'canceling statement due to statement timeout', 'QUERY_TIMEOUT'),
    ('57P03', 'database system starting', 'NEON_ENDPOINT_UNAVAILABLE'),
    (None, 'endpoint is disabled', 'NEON_ENDPOINT_UNAVAILABLE'),
    ('08006', 'connection failed', 'CONNECTION_INTERRUPTED'),
    ('42P01', 'missing relation', 'DATABASE_DEPENDENCY_MISSING'),
    ('53400', 'configuration limit exceeded', 'PG_RESOURCE_LIMIT'),
    (None, 'connection refused', 'NETWORK_UNREACHABLE'),
    (None, 'unrecognized failure', 'DATABASE_FAILURE_UNCLASSIFIED'),
])
def test_sanitized_classification(state, message, category, capsys):
    exc = OperationalError('SQL ' + SECRET, {'secret': SECRET}, DriverError(message, state))
    failure = safe_failure(exc)
    assert failure['category'] == category
    emit('startup_failed', stage='db_connect', **failure)
    output = capsys.readouterr().err
    assert SECRET not in output and 'SQL ' not in output
    assert json.loads(output)['category'] == category


def test_pool_timeout_is_not_connect_timeout():
    assert safe_failure(PoolTimeout(SECRET))['category'] == 'POOL_WAIT_TIMEOUT'


@pytest.mark.parametrize('rootcert', ['certs/test-ca.pem', 'system'])
def test_tls_preserved_and_relative_root_resolved(settings, monkeypatch, tmp_path, rootcert):
    import app.core.database as database
    monkeypatch.setattr(database, 'SERVICE_ROOT', tmp_path)
    configured = settings.model_copy(update={'surveillance_database_url': SecretStr(
        'postgresql+psycopg://fake:secret@localhost/fake_test?sslmode=verify-full&sslrootcert=' + rootcert)})
    engine = build_engine(configured)
    try:
        assert engine.url.query['sslmode'] == 'verify-full'
        assert engine.url.query['sslrootcert'] == ('system' if rootcert == 'system' else str((tmp_path / rootcert).resolve()))
        info = runtime_info(configured, engine)
        assert 'secret' not in json.dumps(info)
    finally:
        engine.dispose()


def test_actual_driver_timeout_overrides_url_without_network(settings):
    configured = settings.model_copy(update={'db_connect_timeout': 12,
        'surveillance_database_url': SecretStr('postgresql+psycopg://fake:secret@localhost/fake_test?connect_timeout=29')})
    engine = build_engine(configured)
    class StopBeforeNetwork(Exception):
        pass
    @event.listens_for(engine, 'do_connect')
    def inspect_args(dialect, record, args, kwargs):
        assert kwargs['connect_timeout'] == 12
        assert 'statement_timeout=3000' in kwargs['options']
        raise StopBeforeNetwork()
    try:
        with pytest.raises(StopBeforeNetwork):
            engine.connect()
        assert engine.pool._pre_ping is True
        assert runtime_info(configured, engine)['url_connect_timeout_overridden'] is True
    finally:
        engine.dispose()


def setup_cli(monkeypatch, settings, diagnose=True):
    configured = settings.model_copy(update={'surveillance_database_url': SecretStr(
        f'postgresql+psycopg://vigie_surveillance:secret@{demo.CLOUD_DEMO_HOST}/{demo.CLOUD_DEMO_DATABASE}?sslmode=verify-full&sslrootcert=system'),
        'app_env': 'development'})
    factory = Mock(return_value=configured)
    monkeypatch.setattr('app.core.config.Settings', factory)
    engine = build_engine(configured)
    engine.dispose = Mock(wraps=engine.dispose)
    app = SimpleNamespace(state=SimpleNamespace(database=SimpleNamespace(engine=engine)))
    monkeypatch.setattr('app.main.create_app', Mock(return_value=app))
    uvicorn = Mock()
    monkeypatch.setattr('uvicorn.run', uvicorn)
    argv = ['demo', '--cloud-demo', '--confirm-fictitious-data', '--auto']
    if diagnose:
        argv.append('--diagnose-db')
    monkeypatch.setattr(sys, 'argv', argv)
    return engine, factory, uvicorn


def test_diagnose_never_starts_server_or_auto_detection(settings, monkeypatch, capsys):
    engine, factory, uvicorn = setup_cli(monkeypatch, settings)
    monkeypatch.setattr(demo, 'check_database', Mock())
    inventory = Mock()
    monkeypatch.setattr(demo, 'audit_permissions', inventory)
    assert demo.main() == 0
    factory.assert_called_once_with(detection_auto_enabled=False)
    uvicorn.assert_not_called()
    inventory.assert_called_once()
    engine.dispose.assert_called_once()
    assert 'secret' not in capsys.readouterr().err


def test_cli_reports_exact_failed_stage_without_secret(settings, monkeypatch, capsys):
    engine, factory, uvicorn = setup_cli(monkeypatch, settings)
    def fail(app, target, progress):
        progress('db_migration')
        raise OperationalError(SECRET, {}, DriverError('permission denied', '42501'))
    monkeypatch.setattr(demo, 'check_database', fail)
    assert demo.main() == 1
    uvicorn.assert_not_called()
    output = capsys.readouterr().err
    assert SECRET not in output and 'secret' not in output
    failure = json.loads(output.splitlines()[-1])
    assert failure['stage'] == 'db_migration'
    assert failure['category'] == 'PG_PERMISSION_DENIED'
    engine.dispose.assert_called_once()


@pytest.mark.parametrize('change', [
    {'host': 'other.neon.tech'}, {'database': 'vigie_ci'}, {'username': 'owner'},
    {'query': {'sslmode': 'require'}}, {'query': {'sslmode': 'disable'}},
    {'query': {'sslmode': 'verify-full', 'options': '-c arbitrary=1'}},
])
def test_cloud_guard_is_not_weakened(settings, change):
    from sqlalchemy.engine import make_url
    url = make_url(f'postgresql+psycopg://vigie_surveillance@{demo.CLOUD_DEMO_HOST}/{demo.CLOUD_DEMO_DATABASE}?sslmode=verify-full&sslrootcert=system')
    url = url.set(**change)
    configured = settings.model_copy(update={'app_env': 'development', 'surveillance_database_url': SecretStr(url.render_as_string(hide_password=False))})
    with pytest.raises(ValueError):
        demo.guard(configured, False, True)
