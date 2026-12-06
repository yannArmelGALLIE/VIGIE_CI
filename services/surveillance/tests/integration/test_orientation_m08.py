"""Contrats HTTP et proposition SQL, seulement sur PostgreSQL isolé."""
import runpy
import pytest
from alembic.migration import MigrationContext
from alembic.operations import Operations
from sqlalchemy import inspect, select, text
from app.core.config import SERVICE_ROOT
from app.models import Report
from app.services.orientation import DISCLAIMER
from scripts.run_orientation_demo import demo_engine
from tests.integration.test_reports_api import api, body
from tests.integration.test_business_database import insert, report_values

pytestmark = pytest.mark.integration

@pytest.mark.parametrize('role', [None, 'asc'])
@pytest.mark.parametrize('high,moderate,level', [(True, True, 'high'), (False, True, 'moderate'), (False, False, 'low')])
def test_demo_frontend_contract_and_real_jwt_verification(api, role, high, moderate, level):
    client, app, token = api
    app.state.orientation = demo_engine()
    published = client.get('/api/v1/orientation/rules')
    assert published.headers['X-Orientation-Status'] == 'demo_only'
    assert published.json()['disclaimer'].startswith('Cet outil ne pose pas de diagnostic.')
    assert set(published.json()) == {'version', 'source_urls', 'questions', 'levels', 'rules', 'disclaimer'}
    payload = body()
    payload['severity_answers'] = dict(difficulty_breathing=moderate and not high, extreme_weakness=False, convulsions=high)
    response = client.post('/api/v1/reports', json=payload, headers=token(role) if role else {})
    assert response.status_code == 201, response.text
    result = response.json()
    assert set(result) == {'id', 'source', 'vigilance_level', 'orientation', 'created_at'}
    assert result['vigilance_level'] == level
    assert result['orientation']['disclaimer'] == DISCLAIMER
    assert result['orientation']['message']
    assert next(item['message'] for item in published.json()['levels'] if item['code'] == level) == result['orientation']['message']
    assert client.post('/api/v1/reports', json=payload, headers={'Authorization': 'Bearer invalid'}).status_code == 401
    assert client.post('/api/v1/reports', json=payload, headers=token('supervisor')).status_code == 403
    assert client.post('/api/v1/reports', json=payload, headers=token('admin')).status_code == 403

def test_proposed_migration_roundtrip_preserves_legacy_and_identity(connection):
    before = inspect(connection).get_table_names(schema='identity')
    row = insert(connection, Report, **report_values())
    migration = runpy.run_path(str(SERVICE_ROOT / 'docs/proposals/0003_orientation_version.py.example'))
    context = MigrationContext.configure(connection)
    with Operations.context(context):
        migration['upgrade']()
        column = next(c for c in inspect(connection).get_columns('reports', schema='surveillance') if c['name'] == 'orientation_version')
        assert column['nullable'] and column['default'] is None and column['type'].length == 100
        assert connection.scalar(text('SELECT orientation_version FROM surveillance.reports WHERE id=:id'), {'id': row['id']}) is None
        # Les anciennes écritures ORM et seeds restent compatibles.
        later = insert(connection, Report, **report_values())
        connection.execute(text('UPDATE surveillance.reports SET orientation_version=:version WHERE id=:id'), {'version': 'TEST-ONLY-TRACE', 'id': later['id']})
        assert connection.scalar(text('SELECT orientation_version FROM surveillance.reports WHERE id=:id'), {'id': later['id']}) == 'TEST-ONLY-TRACE'
        migration['downgrade']()
    assert 'orientation_version' not in {c['name'] for c in inspect(connection).get_columns('reports', schema='surveillance')}
    assert connection.scalar(select(Report.id).where(Report.id == row['id'])) == row['id']
    assert inspect(connection).get_table_names(schema='identity') == before
    assert connection.scalar(text('SELECT version_num FROM surveillance.alembic_version_surveillance')) == '0002_surveillance_data'
