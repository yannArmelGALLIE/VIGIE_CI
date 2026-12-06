from datetime import UTC, datetime, timedelta
import time
from uuid import UUID, uuid4
import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.hazmat.primitives import serialization
from fastapi.testclient import TestClient
from sqlalchemy import select, func
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.main import create_app
from app.models import Report
from tests.orientation_fixture import test_engine as make_engine
from tests.integration.test_business_database import D,L,S,U,insert,report_values

pytestmark=pytest.mark.integration
ASC=UUID('00000000-0000-0000-0000-000000000301')
ADMIN=UUID('00000000-0000-0000-0000-000000000302')
OTHER=UUID('66666666-6666-4666-8666-666666666666')

@pytest.fixture
def api(connection,integration_settings,tmp_path):
    key=rsa.generate_private_key(public_exponent=65537,key_size=2048)
    pub=tmp_path/'test.pem'
    pub.write_bytes(key.public_key().public_bytes(serialization.Encoding.PEM,serialization.PublicFormat.SubjectPublicKeyInfo))
    app=create_app(integration_settings.model_copy(update={'jwt_public_key_path':pub}))
    def database():
        with Session(bind=connection,join_transaction_mode='create_savepoint',expire_on_commit=False) as db:yield db
    app.dependency_overrides[get_db]=database
    app.state.orientation=make_engine()
    def token(role='asc'):
        now=int(time.time())
        payload=dict(sub=str({'asc':ASC,'supervisor':U,'admin':ADMIN}[role]),username='fictif',role=role,
            district_id=str(D) if role!='admin' else None,locality_id=str(L) if role=='asc' else None,
            iss='vigie-ci-auth',aud='vigie-ci-api',iat=now,exp=now+3600)
        return {'Authorization':'Bearer '+jwt.encode(payload,key,algorithm='RS256')}
    with TestClient(app) as client:yield client,app,token

def body(**changes):
    return dict(syndrome_id=str(S),locality_id=str(L),onset_date=datetime.now(UTC).date().isoformat(),
        age_group='25-44',sex='unspecified',household_count=2,severity_answers={'test_a':False,'test_b':True},**changes)

@pytest.mark.parametrize('role',[None,'asc'])
def test_create_persist_and_serialize(api,connection,role):
    client,app,token=api
    response=client.post('/api/v1/reports',json=body(),headers=token(role) if role else {})
    assert response.status_code==201,response.text
    data=response.json();row=connection.execute(select(Report).where(Report.id==UUID(data['id']))).mappings().one()
    assert row['source']==('asc' if role else 'citizen')
    assert row['reported_by']==(ASC if role else None)
    assert data['vigilance_level']=='moderate' and data['created_at'].endswith('Z')
    assert set(data)=={'id','source','vigilance_level','orientation','created_at'}
    detail=client.get('/api/v1/reports/'+data['id'],headers=token())
    assert detail.status_code==200 and 'reported_by' not in detail.json()
    assert detail.json()['household_count']==2

@pytest.mark.parametrize('role',['supervisor','admin'])
def test_create_rejects_roles(api,role):
    client,_,token=api
    assert client.post('/api/v1/reports',json=body(),headers=token(role)).status_code==403

@pytest.mark.parametrize('headers',[{'Authorization':'Bearer invalid'},{'Authorization':''},{'Authorization':'Basic abc'}])
def test_bad_token_not_anonymous(api,headers):
    assert api[0].post('/api/v1/reports',json=body(),headers=headers).status_code==401

@pytest.mark.parametrize('field,value',[
    ('locality_id',str(uuid4())),('syndrome_id',str(uuid4())),
    ('locality_id','00000000-0000-0000-0000-000000000099'),('syndrome_id','00000000-0000-0000-0000-000000000199'),
    ('onset_date',(datetime.now(UTC).date()+timedelta(days=1)).isoformat()),
    ('household_count',2147483648),('source','asc'),('reported_by',str(ASC)),('vigilance_level','low'),('created_at','2026-12-05T00:00:00Z'),
    ('severity_answers',{}),('severity_answers',{'test_a':True,'test_b':True,'injected':False})])
def test_invalid_create_has_no_insert(api,connection,field,value):
    payload=body();payload[field]=value
    before=connection.scalar(select(func.count()).select_from(Report))
    response=api[0].post('/api/v1/reports',json=payload)
    assert response.status_code==422,response.text
    assert connection.scalar(select(func.count()).select_from(Report))==before

def test_unapproved_orientation_no_insert(api,connection):
    client,app,_=api
    app.state.orientation.config.status='pending_validation'
    assert client.post('/api/v1/reports',json=body()).status_code==503
    assert connection.scalar(select(func.count()).select_from(Report))==0

def test_scoping_filters_pagination_and_stable_order(api,connection):
    client,_,token=api
    now=datetime.now(UTC)
    ids=[UUID(int=900+i) for i in range(3)]
    for id in ids:insert(connection,Report,**report_values(),id=id,created_at=now)
    values=report_values();values['locality_id']=OTHER
    outside=insert(connection,Report,**values)
    payload=body();payload['locality_id']=str(OTHER)
    assert client.post('/api/v1/reports',json=payload,headers=token()).status_code==403
    for role in ('asc','supervisor'):
        auth=token(role)
        first=client.get('/api/v1/reports?page_size=2',headers=auth).json()
        second=client.get('/api/v1/reports?page=2&page_size=2',headers=auth).json()
        assert first['total']==3 and first['total_pages']==2
        assert [i['id'] for i in first['items']+second['items']]==[str(i) for i in reversed(ids)]
        assert client.get('/api/v1/reports/'+str(outside['id']),headers=auth).status_code==404
        assert client.get('/api/v1/reports?locality_id='+str(OTHER),headers=auth).status_code==403
        params=dict(start_date=now.date().isoformat(),end_date=now.date().isoformat(),syndrome_id=str(S),locality_id=str(L),source='citizen',vigilance_level='low')
        assert client.get('/api/v1/reports',params=params,headers=auth).json()['total']==3
        params['start_date']=(now.date()+timedelta(days=1)).isoformat()
        assert client.get('/api/v1/reports',params=params,headers=auth).status_code==422
    assert client.get('/api/v1/reports',headers=token('admin')).status_code==403
    assert client.get('/api/v1/reports').status_code==401
    assert client.get('/api/v1/reports/not-uuid',headers=token()).status_code==422
    assert client.get('/api/v1/reports/'+str(uuid4()),headers=token()).status_code==404
    assert client.get('/api/v1/reports?page_size=101',headers=token()).status_code==422


def test_same_district_other_locality_and_date_boundaries(api,connection):
    client,_,token=api
    values=report_values();values['locality_id']=UUID(int=100)
    row=insert(connection,Report,**values,created_at=datetime(2026,12,4,23,59,59,tzinfo=UTC))
    next_day=insert(connection,Report,**values,created_at=datetime(2026,12,5,0,0,tzinfo=UTC))
    assert client.get('/api/v1/reports/'+str(row['id']),headers=token()).status_code==404
    assert client.get('/api/v1/reports/'+str(row['id']),headers=token('supervisor')).status_code==200
    response=client.get('/api/v1/reports',params={'start_date':'2026-12-04','end_date':'2026-12-04'},headers=token('supervisor'))
    assert [r['id'] for r in response.json()['items']]==[str(row['id'])]
    assert client.get('/api/v1/reports?source=asc',headers=token('supervisor')).json()['total']==0


def test_failed_commit_rolls_back_and_masks_database_error(api,connection,monkeypatch):
    from sqlalchemy.exc import OperationalError
    def fail_commit(self):
        raise OperationalError('sensitive-statement',{},Exception('sensitive-marker'))
    monkeypatch.setattr(Session,'commit',fail_commit)
    response=api[0].post('/api/v1/reports',json=body())
    assert response.status_code==503 and 'sensitive' not in response.text
    assert connection.scalar(select(func.count()).select_from(Report))==0
