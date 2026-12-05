from concurrent.futures import ThreadPoolExecutor
from datetime import UTC,datetime,date
from threading import Barrier,Event
import time
from uuid import UUID
import pytest
from fastapi import HTTPException
from fastapi.testclient import TestClient
from sqlalchemy import select,func,text,event
from sqlalchemy.orm import Session,sessionmaker
from sqlalchemy.exc import IntegrityError
from app.models import Report,Alert,AlertHistory
from app.services.detection import evaluate_district
from app.services.alerts import change_status
from app.services.detection_runner import DetectionRunner
from app.schemas.business import AlertStatusUpdate
from app.main import create_app
from tests.integration.test_business_database import D,L,S,report_values
from tests.integration.test_security_database import supervisor

pytestmark=pytest.mark.integration
J=date(2026,12,5)

@pytest.fixture
def committed(migrated_engine,integration_settings):
    assert migrated_engine.url.database.endswith('_test')
    try:yield migrated_engine
    finally:
        # Nettoyage des données exclusivement dans le cluster de test éphémère.
        with migrated_engine.begin() as c:
            c.execute(text('TRUNCATE surveillance.message_localities, surveillance.prevention_messages, surveillance.alert_history, surveillance.alerts, surveillance.alert_detection_state, surveillance.alert_settings, surveillance.reports'))


def prepare(engine):
    with Session(engine) as db,db.begin():
        for _ in range(5):db.add(Report(**report_values(),created_at=datetime(2026,12,4,tzinfo=UTC)))


def test_two_evaluations_and_two_decisions_are_serialized(committed):
    prepare(committed);barrier=Barrier(2)
    def evaluate():
        with Session(committed) as db,db.begin():
            barrier.wait(timeout=10)
            return evaluate_district(db,D,J)['created_alerts']
    with ThreadPoolExecutor(2) as pool:
        futures=[pool.submit(evaluate) for _ in range(2)]
        assert sorted(f.result(timeout=15) for f in futures)==[0,1]
    with Session(committed) as db:
        alert=db.scalars(select(Alert)).one();id=alert.id
        assert db.scalar(select(func.count()).select_from(AlertHistory))==1
    barrier=Barrier(2)
    def decide():
        try:
            with Session(committed) as db,db.begin():
                barrier.wait(timeout=10)
                change_status(db,supervisor(),id,AlertStatusUpdate(status='validated',comment='Concurrent fictif'))
                return 200
        except HTTPException as e:return e.status_code
    with ThreadPoolExecutor(2) as pool:
        futures=[pool.submit(decide) for _ in range(2)]
        assert sorted(f.result(timeout=15) for f in futures)==[200,409]
    with Session(committed) as db:
        assert db.scalar(select(func.count()).select_from(AlertHistory))==2
        assert db.get(Alert,id).status=='validated'


def test_history_failure_rolls_back_status_and_snapshot_is_immutable(committed):
    prepare(committed)
    with Session(committed) as db,db.begin():evaluate_district(db,D,J)
    with Session(committed) as db:id=db.scalars(select(Alert.id)).one()
    def reject_history(mapper,connection,target):
        if target.previous_status is not None:raise RuntimeError('simulated history failure')
    event.listen(AlertHistory,'before_insert',reject_history)
    try:
        with pytest.raises(RuntimeError):
            with Session(committed) as db,db.begin():change_status(db,supervisor(),id,AlertStatusUpdate(status='rejected',comment='Fictif'))
    finally:event.remove(AlertHistory,'before_insert',reject_history)
    with Session(committed) as db:
        assert db.get(Alert,id).status=='pending'
        assert db.scalar(select(func.count()).select_from(AlertHistory))==1
    with pytest.raises(IntegrityError):
        with committed.begin() as c:c.execute(text('UPDATE surveillance.alerts SET threshold=999 WHERE id=:id'),{'id':id})


def test_automatic_startup_lifecycle_and_retry_after_missing_dependencies(committed,integration_settings,monkeypatch):
    prepare(committed)
    config=integration_settings.model_copy(update={'detection_auto_enabled':True,'detection_poll_seconds':1,
        'detection_demo_as_of':J,'detection_demo_acknowledged':True})
    app=create_app(config)
    with TestClient(app):
        deadline=time.monotonic()+10
        while time.monotonic()<deadline:
            with Session(committed) as db:
                if db.scalar(select(func.count()).select_from(Alert))==1:break
            time.sleep(.05)
        else:pytest.fail('Le démarrage automatique ne détecte pas le foyer.')
        assert app.state.detection.thread.is_alive()
    assert app.state.detection.thread is None
    factory=sessionmaker(committed)
    runner=DetectionRunner(factory,config)
    def unavailable():raise RuntimeError('unavailable')
    runner.session_factory=unavailable
    assert runner.run_once() is False
    runner.session_factory=factory
    assert runner.run_once() is True
    with Session(committed) as db:assert db.scalar(select(func.count()).select_from(Alert))==1


def test_scheduler_utc_rollover_without_new_report(committed,integration_settings,monkeypatch):
    from app.services import detection_runner
    prepare(committed)
    config=integration_settings.model_copy(update={'detection_auto_enabled':True,'detection_poll_seconds':1})
    factory=sessionmaker(committed)
    runner=DetectionRunner(factory,config)
    monkeypatch.setattr(detection_runner,'reference_date',lambda _:date(2026,12,4))
    assert runner.run_once()
    with Session(committed) as db:assert db.scalar(select(func.count()).select_from(Alert))==0
    monkeypatch.setattr(detection_runner,'reference_date',lambda _:date(2026,12,5))
    assert runner.run_once()
    with Session(committed) as db:assert db.scalar(select(func.count()).select_from(Alert))==1


def test_report_notification_observes_committed_data_and_excludes_today(committed,integration_settings,monkeypatch):
    from tests.orientation_fixture import test_engine as make_engine
    from tests.integration.test_reports_api import body
    config=integration_settings.model_copy(update={'detection_auto_enabled':True,'detection_poll_seconds':1})
    app=create_app(config);app.state.orientation=make_engine()
    observations=[]
    original=app.state.detection.request_evaluation
    def observe_then_wake():
        with Session(committed) as db:observations.append(db.scalar(select(func.count()).select_from(Report)))
        original()
    monkeypatch.setattr(app.state.detection,'request_evaluation',observe_then_wake)
    with TestClient(app) as client:
        result=client.post('/api/v1/reports',json=body())
        assert result.status_code==201 and observations==[1]
        deadline=time.monotonic()+10
        from app.models import AlertDetectionState
        while time.monotonic()<deadline:
            with Session(committed) as db:
                if db.get(AlertDetectionState,(L,S)) is not None:
                    assert db.scalar(select(func.count()).select_from(Alert))==0
                    break
            time.sleep(.05)
        else:pytest.fail('Le signalement ne réveille pas la détection.')
