from datetime import UTC, datetime, timedelta
from decimal import Decimal
from types import SimpleNamespace
from uuid import uuid4
import pytest
from pydantic import ValidationError
from sqlalchemy.orm import configure_mappers
from app.models import Base, Alert, AlertHistory, PreventionMessage, MessageLocality
from app.schemas.business import (ReportCreate, ReportResponse, AlertMetrics,
    AlertSettingsUpdate, AlertStatusUpdate, MessageCreate, MessageUpdate, Page,
    PaginationParams)

pytestmark = pytest.mark.unit


def report_data():
    return dict(syndrome_id=uuid4(),locality_id=uuid4(),onset_date=datetime.now(UTC).date(),
                age_group='25-44',sex='unspecified',household_count=1,severity_answers={})


@pytest.mark.parametrize('field,value', [
 ('reported_by',str(uuid4())),('source','asc'),('vigilance_level','high'),
 ('id',str(uuid4())),('created_at','2026-12-05T00:00:00Z'),
 ('household_count',0),('household_count',True),('household_count',1.2),
 ('sex','invalid'),('age_group','unknown'),
 ('onset_date',(datetime.now(UTC)+timedelta(days=1)).date()),
 ('severity_answers',{'example':'true'}),('severity_answers',{'example':1}),
])
def test_report_rejects_invalid_or_server_fields(field,value):
    data=report_data(); data[field]=value
    with pytest.raises(ValidationError): ReportCreate(**data)


def test_report_json_and_utc_response():
    request=ReportCreate.model_validate_json(ReportCreate(**report_data()).model_dump_json())
    response=ReportResponse(**request.model_dump(),id=uuid4(),source='citizen',vigilance_level='low',created_at='2026-12-05T03:00:00+03:00')
    assert response.model_dump(mode='json')['created_at']=='2026-12-05T00:00:00Z'
    assert 'reported_by' not in response.model_dump()
    with pytest.raises(ValidationError): ReportResponse(**request.model_dump(),id=uuid4(),source='citizen',vigilance_level='low',created_at='2026-12-05T00:00:00')


@pytest.mark.parametrize('field,value', [('window_days',0),('window_days',10),('window_days',True),('multiplier',0),('multiplier','NaN'),('multiplier','2.0001'),('minimum_reports',0),('reference_periods',4),('updated_by',str(uuid4())),('updated_at','2026-12-05T00:00:00Z')])
def test_detection_settings_validation(field,value):
    data=dict(window_days=7,multiplier=2,minimum_reports=5);data[field]=value
    with pytest.raises(ValidationError): AlertSettingsUpdate(**data)


@pytest.mark.parametrize('extra', [{'metrics':{}},{'changed_by':str(uuid4())},{'created_at':'2026-12-05T00:00:00Z'},{'status':'pending'},{'comment':'  '}])
def test_status_update_controls(extra):
    data=dict(status='validated',comment='Décision fictive');data.update(extra)
    with pytest.raises(ValidationError):AlertStatusUpdate(**data)


def test_snapshot_metrics_mapping_and_numeric_json():
    d=datetime.now(UTC).date()
    alert=SimpleNamespace(recent_count=18,reference_count=16,reference_average=Decimal('4'),threshold=Decimal('8'),multiplier_used=Decimal('2'),minimum_used=5,window_days_used=7,reference_periods_used=4,recent_start_date=d,recent_end_date=d,reference_start_date=d,reference_end_date=d)
    payload=AlertMetrics.from_alert(alert).model_dump(mode='json')
    assert payload['increase_ratio']==4.5 and isinstance(payload['threshold'],float)
    alert.reference_average=Decimal('0')
    assert AlertMetrics.from_alert(alert).increase_ratio is None


def message_data():
    return dict(title='Titre fictif',content='Contenu fictif',syndrome_id=uuid4(),locality_ids=[uuid4()])


@pytest.mark.parametrize('extra',[{'locality_ids':[]},{'title':' '},{'title':'x'*201},{'created_by':str(uuid4())},{'published_by':str(uuid4())},{'published_at':'2026-12-05T00:00:00Z'},{'status':'archived'},{'is_priority':True}])
def test_message_creation_validation(extra):
    data=message_data();data.update(extra)
    with pytest.raises(ValidationError):MessageCreate(**data)


def test_message_patch_distinguishes_absent_and_null():
    assert MessageUpdate().model_dump(exclude_unset=True)=={}
    assert MessageUpdate(alert_id=None,source_url=None).model_dump(exclude_unset=True)=={'alert_id':None,'source_url':None}
    for name in ('title','content','syndrome_id','locality_ids','status'):
        with pytest.raises(ValidationError):MessageUpdate(**{name:None})
    assert MessageUpdate(status='archived').status=='archived'
    identifier=uuid4()
    with pytest.raises(ValidationError):MessageCreate(**{**message_data(),'locality_ids':[identifier,identifier]})


def test_pagination_limits_and_empty_page():
    assert Page[int](items=[],total=0,page=1,page_size=20,total_pages=0).total_pages==0
    with pytest.raises(ValidationError):PaginationParams(page_size=101)
    with pytest.raises(ValidationError):Page[int](items=[],total=21,page=1,page_size=20,total_pages=1)


def test_model_relationships_and_external_descriptors():
    configure_mappers()
    assert Alert.history.property.mapper.class_ is AlertHistory
    assert PreventionMessage.locality_links.property.mapper.class_ is MessageLocality
    assert len([t for t in Base.metadata.tables.values() if t.schema=='surveillance'])==7
    assert all(t.info.get('external') for t in Base.metadata.tables.values() if t.schema=='identity')
