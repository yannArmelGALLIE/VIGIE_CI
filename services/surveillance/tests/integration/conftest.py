import os
import pytest
from alembic import command
from alembic.config import Config
from sqlalchemy import text
from sqlalchemy.engine import make_url
from app.core.config import SERVICE_ROOT, Settings
from app.core.database import build_engine


@pytest.fixture
def integration_settings(public_key_path):
    url = os.environ.get('TEST_SURVEILLANCE_DATABASE_URL')
    if not url:
        pytest.skip('TEST_SURVEILLANCE_DATABASE_URL absent : base isolée requise.')
    parsed = make_url(url)
    if parsed.drivername != 'postgresql+psycopg' or not (parsed.database or '').endswith('_test'):
        pytest.fail('Les tests exigent PostgreSQL et une base dédiée suffixée _test.')
    return Settings(_env_file=None, app_env='test', surveillance_database_url=url, jwt_public_key_path=public_key_path)


@pytest.fixture
def migration_config(integration_settings, monkeypatch):
    monkeypatch.setenv('SURVEILLANCE_DATABASE_URL', integration_settings.surveillance_database_url.get_secret_value())
    monkeypatch.setenv('JWT_PUBLIC_KEY_PATH', str(integration_settings.jwt_public_key_path))
    return Config(str(SERVICE_ROOT / 'alembic.ini'))


@pytest.fixture
def migrated_engine(integration_settings, migration_config):
    # Les fixtures Identity doivent déjà avoir été installées dans la base isolée.
    command.upgrade(migration_config, 'head')
    engine = build_engine(integration_settings)
    yield engine
    engine.dispose()


@pytest.fixture
def connection(migrated_engine):
    with migrated_engine.connect() as connection:
        transaction = connection.begin()
        try:
            yield connection
        finally:
            transaction.rollback()
