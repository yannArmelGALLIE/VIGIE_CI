from types import SimpleNamespace

import pytest
from fastapi import FastAPI, HTTPException
from fastapi.testclient import TestClient
from pydantic import SecretStr
from app.routers.orientation import router
from app.services.orientation import RuleSet, OrientationEngine
from scripts.run_orientation_demo import demo_engine, guard, CODES


@pytest.mark.parametrize('breathing,weakness,convulsions,expected', [
    (False, False, False, 'low'), (True, False, False, 'moderate'), (False, True, False, 'moderate'),
    (False, False, True, 'high'), (True, True, False, 'high'), (True, False, True, 'high'),
    (False, True, True, 'high'), (True, True, True, 'high')])
def test_scenarios(breathing, weakness, convulsions, expected):
    engine = demo_engine()
    answers = {'difficulty_breathing': breathing, 'extreme_weakness': weakness, 'convulsions': convulsions}
    for code in CODES:
        level, message = engine.evaluate(code, answers, '25-44')
        assert level == expected
        assert message and 'simulation' not in message.lower()


@pytest.mark.parametrize('answers', [{}, {'difficulty_breathing': True}, {'difficulty_breathing': True, 'extreme_weakness': False, 'convulsions': 1},
                                     {'difficulty_breathing': False, 'extreme_weakness': False, 'convulsions': False, 'demo_fictif': True}])
def test_incomplete_or_foreign_answers_rejected(answers):
    with pytest.raises(HTTPException) as exc:
        demo_engine().evaluate(CODES[0], answers, '25-44')
    assert exc.value.status_code == 422


def test_public_contract_and_no_approval():
    app = FastAPI()
    app.state.orientation = demo_engine()
    app.include_router(router, prefix='/api/v1')
    response = TestClient(app).get('/api/v1/orientation/rules')
    assert response.status_code == 200
    assert response.headers['X-Orientation-Status'] == 'demo_only'
    body = response.json()
    assert body['disclaimer'].startswith('Cet outil ne pose pas de diagnostic.')
    assert 'simulation' not in response.text.lower()
    assert [(q['key'], q['label']) for q in body['questions']] == [
        ('difficulty_breathing', 'La personne a-t-elle du mal à respirer ?'),
        ('extreme_weakness', 'Est-elle très faible ou ne peut-elle plus se lever ?'),
        ('convulsions', 'A-t-elle eu des convulsions ou perdu connaissance ?')]
    assert all(q['syndrome_codes'] == CODES for q in body['questions'])
    assert {l['code']: l['message'] for l in body['levels']}['high'] == 'Rendez-vous sans attendre au centre de santé le plus proche ou appelez les secours.'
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
