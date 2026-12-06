from types import SimpleNamespace

import pytest
from fastapi import FastAPI, HTTPException
from fastapi.testclient import TestClient
from pydantic import SecretStr
from app.routers.orientation import router
from app.services.orientation import RuleSet, OrientationEngine
from scripts.run_orientation_demo import demo_engine, guard, CODES


@pytest.mark.parametrize('high,moderate,expected', [(False, False, 'low'), (False, True, 'moderate'), (True, False, 'high'), (True, True, 'high')])
def test_scenarios(high, moderate, expected):
    engine = demo_engine()
    for code in CODES:
        level, message = engine.evaluate(code, {'demo_fictif': True, 'demo_niveau_eleve': high, 'demo_niveau_modere': moderate}, '25-44')
        assert level == expected
        assert 'SIMULATION' in message


def test_ack_required():
    with pytest.raises(HTTPException) as exc:
        demo_engine().evaluate(CODES[0], {'demo_fictif': False, 'demo_niveau_eleve': False, 'demo_niveau_modere': False}, '25-44')
    assert exc.value.status_code == 422


def test_public_contract_and_no_approval():
    app = FastAPI()
    app.state.orientation = demo_engine()
    app.include_router(router, prefix='/api/v1')
    response = TestClient(app).get('/api/v1/orientation/rules')
    assert response.status_code == 200
    assert response.headers['X-Orientation-Status'] == 'demo_only'
    assert 'SIMULATION' in response.json()['disclaimer']
    assert set(response.json()) == {'version', 'source_urls', 'questions', 'levels', 'rules', 'disclaimer'}
    assert app.state.orientation.config.approval_reference is None
    with pytest.raises(ValueError):
        RuleSet.model_validate(app.state.orientation.config.model_dump())


@pytest.mark.parametrize('db,env,local,ok', [('vigie_ci', 'development', False, False), ('vigie_ci_dev', 'development', True, True), ('vigie_ci_demo', 'development', False, True), ('vigie_ci_demo', 'production', False, False), ('vigie_ci_dev', 'development', False, False)])
def test_guard(db, env, local, ok):
    s = SimpleNamespace(app_env=env, surveillance_database_url=SecretStr('postgresql+psycopg://vigie_surveillance@localhost/' + db))
    if ok:
        assert guard(s, local) == db
    else:
        with pytest.raises(ValueError):
            guard(s, local)


def test_pending_unchanged():
    c = RuleSet(version='pending', status='pending_validation', source_urls=[], questions=[], levels=[], rules=[])
    with pytest.raises(HTTPException) as exc:
        OrientationEngine(c).evaluate(CODES[0], {}, '25-44')
    assert exc.value.status_code == 503
