from datetime import UTC, date, datetime
from decimal import Decimal
from threading import Event
from unittest.mock import MagicMock
import pytest
from pydantic import ValidationError
from app.services.detection import windows,statistics
from app.services.detection_runner import DetectionRunner,reference_date
from app.core.config import Settings

pytestmark=pytest.mark.unit

@pytest.mark.parametrize('w',[1,7,9])
def test_utc_windows(w):
    start,recent,end=windows(date(2026,12,5),w)
    assert end==datetime(2026,12,5,tzinfo=UTC)
    assert (end-recent).days==w and (recent-start).days==4*w

@pytest.mark.parametrize('recent,reference,k,m,threshold,above',[
    (18,16,'2',5,'8',True),(4,0,'2',5,'5',False),(5,0,'2',5,'5',True),
    (8,16,'2',5,'8',True),(8,17,'2',5,'8.5',False),(9,17,'2',5,'8.5',True),
    (3,9,'1.333',1,'2.99925',True),(2,9,'1.333',1,'2.99925',False)])
def test_exact_statistics(recent,reference,k,m,threshold,above):
    average,value,trigger=statistics(recent,reference,Decimal(k),m)
    assert average==Decimal(reference)/4 and value==Decimal(threshold) and trigger is above

@pytest.mark.parametrize('changes',[
    {'detection_demo_acknowledged':False}, {'app_env':'production'},
    {'surveillance_database_url':'postgresql+psycopg://a:b@localhost/vigie_ci'}])
def test_demo_guard(settings,changes):
    values=settings.model_dump();values.update(detection_demo_as_of=date(2026,12,5),detection_demo_acknowledged=True)
    values.update(changes)
    with pytest.raises(ValidationError):Settings(_env_file=None,**values)

def test_demo_and_real_clock(settings):
    assert reference_date(settings)==datetime.now(UTC).date()
    values=settings.model_dump();values.update(detection_demo_as_of=date(2026,12,5),detection_demo_acknowledged=True)
    assert reference_date(Settings(_env_file=None,**values))==date(2026,12,5)

def test_worker_start_wake_retry_and_stop(settings,monkeypatch):
    config=settings.model_copy(update={'detection_auto_enabled':True,'detection_poll_seconds':1})
    runner=DetectionRunner(None,config);first=Event();second=Event();calls=[]
    def tick():
        calls.append(1)
        (first if len(calls)==1 else second).set()
        return len(calls)>1
    monkeypatch.setattr(runner,'run_once',tick)
    runner.start()
    try:
        assert first.wait(3)
        runner.request_evaluation()
        assert second.wait(3)
    finally:runner.stop()
    assert runner.thread is None

def test_dependency_failure_is_retryable_without_secret(settings,caplog):
    factory=MagicMock(side_effect=RuntimeError('sensitive-marker'))
    assert DetectionRunner(factory,settings).run_once() is False
    assert 'sensitive-marker' not in caplog.text
