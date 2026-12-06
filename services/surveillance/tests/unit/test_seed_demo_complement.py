from datetime import date
from uuid import uuid4
from app.schemas.business import AgeGroup, Sex
from scripts.seed_demo_complement import CODES, generate


def test_complement_is_deterministic_valid_and_asc_scoped():
    loc, bg, asc = uuid4(), uuid4(), [uuid4(), uuid4()]
    syn = {c: uuid4() for c in CODES}
    args = dict(seed=1, outbreak_code='acute_diarrhea', asc_outbreak=12, asc_per_syndrome=18, background_per_syndrome=10)
    rows = generate(date(2026, 12, 6), loc, syn, asc, bg, **args)
    assert rows == generate(date(2026, 12, 6), loc, syn, asc, bg, **args)
    assert len({r['id'] for r in rows}) == len(rows) == 12 + 3 * 18 + 4 * 10
    ascs = [r for r in rows if r['source'] == 'asc']
    assert len(ascs) == 66 and all(r['reported_by'] in asc and r['locality_id'] == loc for r in ascs)
    assert all(r['reported_by'] is None for r in rows if r['source'] == 'citizen')
    for r in rows:
        assert r['age_group'] in set(AgeGroup) and r['sex'] in set(Sex) and 1 <= r['household_count'] <= 6
        assert 0 <= (r['created_at'].date() - r['onset_date']).days <= 3
        assert 1 <= (date(2026, 12, 6) - r['created_at'].date()).days <= 45
        assert set(r['severity_answers']) == {'difficulty_breathing', 'extreme_weakness', 'convulsions'}
        assert r['severity_answers']['convulsions'] == (r['vigilance_level'] == 'high')
