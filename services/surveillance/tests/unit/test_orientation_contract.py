"""Tests de logique fictive, jamais une validation clinique."""
import json
import pytest
from fastapi import HTTPException
from pydantic import ValidationError
from app.core.config import SERVICE_ROOT
from app.schemas.business import AgeGroup
from app.services.orientation import RuleSet, OrientationEngine, DISCLAIMER, HIGH_MESSAGE, load_engine
from tests.orientation_fixture import test_engine as make_engine

pytestmark = pytest.mark.unit
CODES = ['fever_rash', 'fever_cough', 'acute_diarrhea', 'fever_only']

@pytest.mark.parametrize('code', CODES)
@pytest.mark.parametrize('age', list(AgeGroup))
def test_fictitious_coverage(code, age):
    assert make_engine().evaluate(code, {'test_a': True, 'test_b': False}, age) == ('high', HIGH_MESSAGE)

@pytest.mark.parametrize('target,key,value', [
    ('root', 'version', '  '), ('root', 'source_urls', ['file:///rules']),
    ('root', 'source_urls', ['https://user:secret@example.invalid']),
    ('question', 'key', 'bad key'), ('question', 'label', ' '),
    ('question', 'syndrome_codes', ['unknown']),
    ('question', 'syndrome_codes', ['fever_only', 'fever_only']),
    ('rule', 'priority', True), ('rule', 'priority', '1'),
    ('rule', 'description', ' '), ('rule', 'age_groups', ['0-4', '0-4']),
    ('rule', 'age_groups', ['12-14']), ('rule', 'answers', {'unknown': True}),
    ('rule', 'answers', {'test_a': 1}), ('rule', 'answers', {'test_a': None}),
    ('rule', 'syndrome_codes', ['unknown']),
    ('level', 'message', ' '),
])
def test_bad_config_rejected(target, key, value):
    data = make_engine().config.model_dump(mode='json')
    location = data if target == 'root' else data[{'question': 'questions', 'rule': 'rules', 'level': 'levels'}[target]][0]
    location[key] = value
    with pytest.raises(ValidationError):
        RuleSet.model_validate(data)

def test_duplicate_levels_and_priorities_and_keys_rejected():
    for key in ('levels', 'rules', 'questions'):
        data = make_engine().config.model_dump(mode='json')
        data[key].append(data[key][0])
        with pytest.raises(ValidationError):
            RuleSet.model_validate(data)

def test_pending_still_requires_defined_rule_level():
    data = make_engine().config.model_dump(mode='json')
    data.update(status='pending_validation', levels=[])
    with pytest.raises(ValidationError):
        RuleSet.model_validate(data)

def test_high_message_is_mandatory_for_clinical_approved_config():
    data = make_engine().config.model_dump(mode='json')
    data['levels'][2]['message'] = 'FICTIF incorrect'
    with pytest.raises(ValidationError):
        RuleSet.model_validate(data)

def test_lower_level_cannot_mask_higher_overlapping_rule():
    data = make_engine().config.model_dump(mode='json')
    data['rules'][2].update(priority=1, answers={'test_b': False})
    data['rules'][0]['priority'] = 3
    with pytest.raises(ValidationError, match='masque'):
        RuleSet.model_validate(data)
    # Les groupes disjoints ne constituent pas un conflit de priorité.
    data['rules'][2]['age_groups'] = ['0-4']
    for rule in data['rules'][:2]:
        rule['age_groups'] = ['25-44']
    RuleSet.model_validate(data)

def test_published_conditions_are_generated_and_sorted(tmp_path):
    data = make_engine().config.model_dump(mode='json')
    data['rules'].reverse()
    file = tmp_path / 'fictitious.json'
    file.write_text(json.dumps(data), encoding='utf-8')
    engine = load_engine(file)
    public = engine.public_rules()
    assert public['disclaimer'] == DISCLAIMER
    assert [r['priority'] for r in public['rules']] == [1, 2, 3]
    for actual, published in zip(sorted(engine.config.rules, key=lambda r: r.priority), public['rules']):
        assert set(published) == {'priority', 'description', 'level'}
        for age in actual.age_groups:
            assert age in published['description']
        for code in actual.syndrome_codes:
            assert code in published['description']
        for key, value in actual.answers.items():
            assert f'{key}={str(value).lower()}' in published['description']
    assert engine.evaluate('fever_only', {'test_a': True, 'test_b': True}, '25-44')[0] == 'high'

@pytest.mark.parametrize('answers', [{}, {'test_a': True}, {'test_a': None, 'test_b': False}, {'test_a': 'unknown', 'test_b': False}])
def test_unknown_or_missing_never_becomes_false(answers):
    with pytest.raises(HTTPException) as exc:
        make_engine().evaluate('fever_only', answers, '25-44')
    assert exc.value.status_code == 422

def test_false_answers_without_explicit_rule_have_no_low_fallback():
    data = make_engine().config.model_dump(mode='json')
    data['rules'] = data['rules'][:1]
    engine = OrientationEngine(RuleSet.model_validate(data))
    with pytest.raises(HTTPException) as exc:
        engine.evaluate('fever_only', {'test_a': False, 'test_b': False}, '25-44')
    assert exc.value.status_code == 503

def test_candidate_is_valid_but_never_active():
    candidate = load_engine(SERVICE_ROOT / 'docs/proposals/orientation.candidate.json')
    assert candidate.config.status == 'pending_validation'
    assert candidate.config.approval_reference is None
    # Pas de scénario médical exécuté : vérification du verrou avant toute entrée.
    with pytest.raises(HTTPException) as exc:
        candidate.evaluate('fictitious', {}, 'fictitious')
    assert exc.value.status_code == 503
    active = load_engine(SERVICE_ROOT / 'config/orientation.json')
    assert active.config.version == 'pending-validation-1'
    assert active.config.status == 'pending_validation' and not active.config.rules

def test_malformed_json_does_not_fall_back(tmp_path):
    file = tmp_path / 'invalid.json'
    file.write_text('{', encoding='utf-8')
    with pytest.raises(ValidationError):
        load_engine(file)
