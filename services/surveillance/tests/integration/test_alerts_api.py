from datetime import UTC,date,datetime
from uuid import UUID,uuid4
from sqlalchemy import select,func
import pytest
from app.models import Alert,AlertHistory,AlertSettings,Report
from tests.integration.test_reports_api import api,body
from tests.integration.test_detection import add_reports,J
from tests.integration.test_business_database import D,L,S,U

pytestmark=pytest.mark.integration


def evaluate(api):
    client,app,token=api
    app.state.settings=app.state.settings.model_copy(update={'detection_demo_as_of':J})
    response=client.post('/api/v1/alerts/evaluate',headers=token('supervisor'))
    assert response.status_code==200,response.text
    return response


def test_end_to_end_permissions_settings_and_decisions(api,connection):
    client,app,token=api;auth=token('supervisor')
    add_reports(connection,5,datetime(2026,12,4,tzinfo=UTC))
    other=UUID('66666666-6666-4666-8666-666666666666')
    add_reports(connection,20,datetime(2026,12,4,tzinfo=UTC),locality_id=other)
    assert evaluate(api).json()['created_alerts']==1
    assert evaluate(api).json()['created_alerts']==0
    response=client.get('/api/v1/alerts',headers=auth)
    assert response.status_code==200 and response.json()['total']==1
    item=response.json()['items'][0];id=item['id']
    assert item['locality']['id']==str(L) and item['metrics']['increase_ratio'] is None
    assert client.get('/api/v1/alerts/'+id,headers=auth).json()==item
    filters=dict(status='pending',locality_id=str(L),syndrome_id=str(S),start_date=datetime.now(UTC).date().isoformat(),end_date=datetime.now(UTC).date().isoformat(),page_size=1)
    assert client.get('/api/v1/alerts',params=filters,headers=auth).json()['total']==1
    assert client.get('/api/v1/alerts?page=2&page_size=1',headers=auth).json()['items']==[]
    assert client.get('/api/v1/alerts?locality_id='+str(other),headers=auth).status_code==403
    assert client.get('/api/v1/alerts/'+str(uuid4()),headers=auth).status_code==404
    assert client.patch('/api/v1/alerts/'+id+'/status',json={'status':'closed','comment':'Fictif'},headers=auth).status_code==409
    for status in ['validated','closed']:
        assert client.patch('/api/v1/alerts/'+id+'/status',json={'status':status,'comment':'Décision fictive'},headers=auth).status_code==200
    assert client.patch('/api/v1/alerts/'+id+'/status',json={'status':'validated','comment':'Fictif'},headers=auth).status_code==409
    history=client.get('/api/v1/alerts/'+id+'/history?page_size=2',headers=auth).json()
    assert history['total']==3 and history['total_pages']==2
    assert evaluate(api).json()['created_alerts']==0
    settings=client.get('/api/v1/alert-settings',headers=auth).json()
    assert settings['window_days']==7 and settings['minimum_reports']==5 and settings['district_id']==str(D)
    snapshot=item['metrics']
    response=client.put('/api/v1/alert-settings',json={'window_days':7,'multiplier':2,'minimum_reports':10},headers=auth)
    assert response.status_code==200 and response.json()['minimum_reports']==10
    assert client.get('/api/v1/alerts/'+id,headers=auth).json()['metrics']==snapshot
    assert connection.execute(select(AlertSettings.updated_by).where(AlertSettings.district_id==D)).scalar_one()==U
    assert client.put('/api/v1/alert-settings',json={'window_days':7,'multiplier':2,'minimum_reports':5},headers=auth).status_code==200
    assert client.get('/api/v1/alerts',headers=auth).json()['total']==2

@pytest.mark.parametrize('role',[None,'asc','admin'])
def test_supervisor_routes_reject_other_roles(api,role):
    client,_,token=api;headers=token(role) if role else {};id=str(uuid4())
    operations=[('GET','/alerts',None),('GET','/alerts/'+id,None),('GET','/alerts/'+id+'/history',None),
        ('PATCH','/alerts/'+id+'/status',{'status':'validated','comment':'Fictif'}),
        ('POST','/alerts/evaluate',None),('GET','/alert-settings',None),
        ('PUT','/alert-settings',{'window_days':7,'multiplier':2,'minimum_reports':5})]
    for method,path,data in operations:
        assert client.request(method,'/api/v1'+path,headers=headers,json=data).status_code==(401 if role is None else 403)

@pytest.mark.parametrize('data',[{'status':'pending','comment':'Fictif'},{'status':'validated','comment':' '},
    {'status':'validated','comment':'Fictif','changed_by':str(U)}])
def test_invalid_decision_payload(api,data):
    assert api[0].patch('/api/v1/alerts/'+str(uuid4())+'/status',json=data,headers=api[2]('supervisor')).status_code==422

@pytest.mark.parametrize('data',[{'window_days':10,'multiplier':2,'minimum_reports':5},
    {'window_days':7,'multiplier':0,'minimum_reports':5},{'window_days':7,'multiplier':2,'minimum_reports':0},
    {'window_days':7,'multiplier':2,'minimum_reports':5,'district_id':str(D)}])
def test_invalid_settings_payload(api,data):
    assert api[0].put('/api/v1/alert-settings',json=data,headers=api[2]('supervisor')).status_code==422

def test_report_commit_success_even_notification_fails(api,connection,monkeypatch):
    client,app,_=api
    def fail():raise RuntimeError('private-marker')
    monkeypatch.setattr(app.state.detection,'request_evaluation',fail)
    response=client.post('/api/v1/reports',json=body())
    assert response.status_code==201 and 'private-marker' not in response.text
    assert connection.scalar(select(func.count()).select_from(Report))==1

def test_outside_district_alert_resource_and_history(api,connection):
    from tests.integration.test_detection import session
    from app.services.detection import evaluate_district
    other=UUID('66666666-6666-4666-8666-666666666666')
    add_reports(connection,5,datetime(2026,12,4,tzinfo=UTC),locality_id=other)
    with session(connection) as db:
        evaluate_district(db,UUID('55555555-5555-4555-8555-555555555555'),J)
        id=str(db.scalars(select(Alert)).one().id)
        client,_,token=api;headers=token('supervisor')
        for path in ('/api/v1/alerts/'+id,'/api/v1/alerts/'+id+'/history'):
            assert client.get(path,headers=headers).status_code==404
        assert client.patch('/api/v1/alerts/'+id+'/status',json={'status':'rejected','comment':'Fictif'},headers=headers).status_code==404


def test_settings_evaluation_failure_rolls_back_entire_update(api,connection,monkeypatch):
    from sqlalchemy.exc import OperationalError
    from app.routers import alerts as routes
    client,_,token=api;auth=token('supervisor')
    before=client.get('/api/v1/alert-settings',headers=auth).json()
    def fail(*args):raise OperationalError('private-statement',{},Exception('private-secret'))
    monkeypatch.setattr(routes,'evaluate_district',fail)
    response=client.put('/api/v1/alert-settings',headers=auth,json={'window_days':9,'multiplier':3,'minimum_reports':10})
    assert response.status_code==503 and 'private' not in response.text
    assert client.get('/api/v1/alert-settings',headers=auth).json()==before
