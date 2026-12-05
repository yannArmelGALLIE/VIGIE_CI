"""Règles logiques FICTIVES, exclusivement pour tests automatisés."""
from app.services.orientation import RuleSet, OrientationEngine, HIGH_MESSAGE
from app.schemas.business import AgeGroup


def test_engine():
    codes=['acute_diarrhea','fever_cough','fever_only','fever_rash']
    rules=[dict(priority=i+1,description='TEST FICTIF '+level,level=level,
        syndrome_codes=codes,age_groups=list(AgeGroup),answers=answers)
        for i,(level,answers) in enumerate([
            ('high',{'test_a':True}),('moderate',{'test_a':False,'test_b':True}),
            ('low',{'test_a':False,'test_b':False})])]
    return OrientationEngine(RuleSet(version='TEST-ONLY',status='approved',approval_reference='AUTOMATED TEST ONLY',
        source_urls=['https://example.invalid/test-only'],
        questions=[dict(key=k,label='FICTIF '+k,syndrome_codes=codes) for k in ('test_a','test_b')],
        levels=[dict(code=c,label='FICTIF '+c,message=HIGH_MESSAGE if c=='high' else 'Consigne FICTIVE de test') for c in ('low','moderate','high')],rules=rules))
