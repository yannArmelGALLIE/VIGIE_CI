from datetime import UTC,date,datetime,timedelta
from decimal import Decimal
from uuid import UUID
from sqlalchemy import select,func,text
from sqlalchemy.orm import Session
import pytest
from app.models import Report,Alert,AlertHistory,AlertDetectionState
from app.services.detection import evaluate_district,district_settings,lock_district
from app.schemas.business import AlertMetrics,AlertStatusUpdate
from app.services.alerts import change_status,alert_response
from tests.integration.test_business_database import D,L,S,U,report_values,insert
from tests.integration.test_security_database import supervisor
from scripts.seed_reports import references,generate,persist

pytestmark=pytest.mark.integration
J=date(2026,12,5)

def add_reports(connection,n,when,**changes):
    values=report_values();values.update(changes)
    for _ in range(n):insert(connection,Report,**values,created_at=when)

def session(connection):return Session(bind=connection,join_transaction_mode='create_savepoint',expire_on_commit=False)

def test_boundaries_count_rows_and_pair_isolation(connection):
    end=datetime(2026,12,5,tzinfo=UTC)
    for days,n in [(36,10),(35,3),(8,1),(7,3),(1,2),(0,100)]:
        add_reports(connection,n,end-timedelta(days=days),household_count=20)
    add_reports(connection,40,end-timedelta(days=1),syndrome_id=UUID(int=200))
    add_reports(connection,40,end-timedelta(days=1),locality_id=UUID('66666666-6666-4666-8666-666666666666'))
    with session(connection) as db:
        result=evaluate_district(db,D,J)
        row=db.scalars(select(Alert).where(Alert.locality_id==L,Alert.syndrome_id==S)).one()
        assert row.recent_count==5 and row.reference_count==4
        assert row.threshold==5 and row.recent_start_date==date(2026,11,28)
        assert row.reference_start_date==date(2026,10,31) and row.reference_end_date==date(2026,11,27)
        assert result['evaluated_pairs']==2
        assert db.scalar(select(func.count()).select_from(AlertHistory))==2
        assert evaluate_district(db,D,J)['created_alerts']==0

@pytest.mark.parametrize('recent,reference,k,m,expected',[(4,0,'2',5,0),(5,0,'2',5,1),(8,17,'2',5,0),(9,17,'2',5,1),(3,9,'1.333',1,1)])
def test_threshold_cases_and_exact_snapshot_presentation(connection,recent,reference,k,m,expected):
    add_reports(connection,recent,datetime(2026,12,4,tzinfo=UTC))
    add_reports(connection,reference,datetime(2026,11,20,tzinfo=UTC))
    with session(connection) as db:
        lock_district(db,D);settings=district_settings(db,D)
        settings.multiplier=Decimal(k);settings.minimum_reports=m;db.flush()
        assert evaluate_district(db,D,J)['created_alerts']==expected
        if expected:
            alert=db.scalars(select(Alert)).one();db.refresh(alert)
            metrics=AlertMetrics.from_alert(alert)
            assert metrics.threshold==max(Decimal(m),Decimal(k)*Decimal(reference)/4)
            if reference==0:assert metrics.increase_ratio is None
            if k=='1.333':assert alert.threshold==Decimal('2.9993') and metrics.threshold==Decimal('2.99925')

@pytest.mark.parametrize('terminal',['rejected','closed'])
def test_episode_requires_fall_then_new_crossing(connection,terminal):
    add_reports(connection,5,datetime(2026,12,4,tzinfo=UTC))
    with session(connection) as db:
        assert evaluate_district(db,D,J)['created_alerts']==1
        alert=db.scalars(select(Alert)).one()
        if terminal=='closed':change_status(db,supervisor(),alert.id,AlertStatusUpdate(status='validated',comment='Validation fictive'))
        change_status(db,supervisor(),alert.id,AlertStatusUpdate(status=terminal,comment='Décision fictive'))
        assert evaluate_district(db,D,J)['created_alerts']==0
        assert evaluate_district(db,D,date(2026,12,12))['created_alerts']==0
        state=db.get(AlertDetectionState,(L,S));assert state.above_threshold is False
        add_reports(connection,5,datetime(2026,12,11,tzinfo=UTC))
        assert evaluate_district(db,D,date(2026,12,12))['created_alerts']==1
        assert db.scalar(select(func.count()).select_from(Alert))==2
        assert alert.status==terminal

def test_falling_below_does_not_close_active_alert(connection):
    add_reports(connection,5,datetime(2026,12,4,tzinfo=UTC))
    with session(connection) as db:
        evaluate_district(db,D,J);alert=db.scalars(select(Alert)).one()
        evaluate_district(db,D,date(2026,12,12))
        assert alert.status=='pending'
        add_reports(connection,5,datetime(2026,12,11,tzinfo=UTC))
        assert evaluate_district(db,D,date(2026,12,12))['created_alerts']==0

def test_real_seed_sprint_finale_and_history(connection):
    import json
    with session(connection) as db:
        refs=references(db);loc,synd,outbreak,authors=refs
        rows=generate(*refs,as_of=J)
        persist(db,rows,outbreak['id'],synd['acute_diarrhea'],J,dry_run=False)
        assert evaluate_district(db,D,J)['created_alerts']>=1
        alert=db.scalars(select(Alert).where(Alert.locality_id==outbreak['id'],Alert.syndrome_id==synd['acute_diarrhea'])).one()
        payload=alert_response(db,alert).model_dump(mode='json')
        assert payload['metrics']['recent_count']==18 and payload['metrics']['reference_count']==16
        assert payload['metrics']['threshold']==8 and payload['metrics']['increase_ratio']==4.5
        print('GENERATED_ALERT '+json.dumps(payload,ensure_ascii=False))
        assert evaluate_district(db,D,J)['created_alerts']==0
        assert evaluate_district(db,D,date(2026,12,12))['created_alerts']==0
        assert db.get(AlertDetectionState,(outbreak['id'],synd['acute_diarrhea'])).above_threshold is False
        change_status(db,supervisor(),alert.id,AlertStatusUpdate(status='validated',comment='Examen fictif'))
        change_status(db,supervisor(),alert.id,AlertStatusUpdate(status='closed',comment='Clôture fictive'))
        events=db.scalars(select(AlertHistory).where(AlertHistory.alert_id==alert.id)).all()
        assert {(e.previous_status,e.new_status) for e in events}=={(None,'pending'),('pending','validated'),('validated','closed')}
        assert next(e for e in events if e.previous_status is None).changed_by is None
        assert all(e.changed_by==U for e in events if e.previous_status is not None)


def test_custom_nine_day_window_changes_both_periods(connection):
    add_reports(connection,5,datetime(2026,11,26,tzinfo=UTC))
    with session(connection) as db:
        lock_district(db,D);settings=district_settings(db,D)
        settings.window_days=9;db.flush()
        assert evaluate_district(db,D,J)['created_alerts']==1
        alert=db.scalars(select(Alert)).one()
        assert alert.window_days_used==9
        assert alert.recent_start_date==date(2026,11,26) and alert.reference_start_date==date(2026,10,21)
        assert alert.reference_end_date==date(2026,11,25)
