import pytest
from fastapi import HTTPException
from fastapi.testclient import TestClient
from pydantic import ValidationError
from tests.orientation_fixture import test_engine as make_engine
from app.services.orientation import RuleSet, OrientationEngine, DISCLAIMER, HIGH_MESSAGE

pytestmark=pytest.mark.unit

@pytest.mark.parametrize('answers,level',[
    ({'test_a':True,'test_b':True},'high'),({'test_a':False,'test_b':True},'moderate'),
    ({'test_a':False,'test_b':False},'low')])
def test_classification_and_priority(answers,level):
    result=make_engine().evaluate('fever_only',answers,'25-44')
    assert result[0]==level
    if level=='high':assert result[1]==HIGH_MESSAGE

@pytest.mark.parametrize('answers',[{}, {'test_a':True}, {'test_a':False,'test_b':False,'other':True}, {'test_a':1,'test_b':True}])
def test_answers_exact_and_boolean(answers):
    with pytest.raises(HTTPException) as e:make_engine().evaluate('fever_only',answers,'25-44')
    assert e.value.status_code==422

def test_no_fallback_or_age_extrapolation():
    engine=make_engine()
    engine.config.rules=[r.model_copy(update={'age_groups':['0-4']}) for r in engine.config.rules]
    for syndrome,age in [('fever_only','25-44'),('unknown','0-4')]:
        with pytest.raises(HTTPException) as e:engine.evaluate(syndrome,{'test_a':False,'test_b':False},age)
        assert e.value.status_code==503

def test_default_pending_rules_are_public_and_unavailable(app):
    with TestClient(app) as client:
        response=client.get('/api/v1/orientation/rules')
        assert response.status_code==200
        assert response.headers['X-Orientation-Status']=='pending_validation'
        assert response.json()['rules']==[]
        assert response.json()['disclaimer']==DISCLAIMER
    with pytest.raises(HTTPException) as e:app.state.orientation.evaluate('fever_only',{},'25-44')
    assert e.value.status_code==503

@pytest.mark.parametrize('change',[{'approval_reference':None},{'levels':[]},{'rules':[]},
    {'source_urls':[]},{'questions':[]}])
def test_incomplete_approved_config_rejected(change):
    data=make_engine().config.model_dump()
    with pytest.raises(ValidationError):RuleSet.model_validate({**data,**change})

def test_rule_publication_matches_engine():
    engine=make_engine();public=engine.public_rules()
    assert public['version']==engine.config.version
    assert [r['priority'] for r in public['rules']]==[r.priority for r in engine.config.rules]
    assert set(public)=={'version','source_urls','questions','levels','rules','disclaimer'}


def test_many_available_localities_still_cover_four_syndromes():
    from scripts.seed_reports import generate,CODES
    from uuid import UUID
    from datetime import date
    loc=[dict(id=UUID(int=i+1),name='Fictif') for i in range(500)]
    syndromes={code:UUID(int=i+1000) for i,code in enumerate(CODES)}
    rows=generate(loc,syndromes,loc[-1],{},count=300,as_of=date(2026,12,5))
    assert len({r['locality_id'] for r in rows})==8
    assert {r['syndrome_id'] for r in rows}==set(syndromes.values())
    assert len({r['created_at'].date() for r in rows})==45
