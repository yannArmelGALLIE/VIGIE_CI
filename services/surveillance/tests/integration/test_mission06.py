from datetime import UTC, datetime
from uuid import UUID
import pytest
from tests.integration.test_reports_api import api, OTHER
from tests.integration.test_detection import add_reports, J
from tests.integration.test_business_database import L, S
from tests.integration.test_alerts_api import evaluate

pytestmark = pytest.mark.integration


def test_dashboard_counts_dates_and_scope(api, connection):
    client, app, token = api
    auth = token('supervisor')
    app.state.settings = app.state.settings.model_copy(update={'detection_demo_as_of': J})
    add_reports(connection, 5, datetime(2026,12,4,tzinfo=UTC), household_count=3, vigilance_level='high')
    add_reports(connection, 2, datetime(2026,12,5,tzinfo=UTC), household_count=2)
    add_reports(connection, 20, datetime(2026,12,4,tzinfo=UTC), locality_id=OTHER)
    assert evaluate(api).json()['created_alerts'] == 1
    def get(path, **params):
        response = client.get('/api/v1/dashboard/'+path, headers=auth, params=params)
        assert response.status_code == 200, response.text
        return response.json()
    assert get('summary') == dict(total_reports=7,total_symptomatic_people_reported=19,localities_count=1,pending_alerts=1,validated_alerts=0,high_vigilance_reports=5)
    daily = get('timeseries')
    assert len(daily)==30 and daily[0]['reports_count']==0
    assert [r['reports_count'] for r in daily[-2:]] == [5,2]
    assert get('localities')[0]['reports_count']==7
    assert get('syndromes')[0]['syndrome_id']==str(S)
    assert get('summary',start_date='2026-12-05',end_date='2026-12-05')['pending_alerts']==1
    assert get('summary',start_date='2026-12-05',end_date='2026-12-05')['total_reports']==2
    assert client.get('/api/v1/dashboard/summary',headers=auth,params={'locality_id':str(OTHER)}).status_code==403
    assert client.get('/api/v1/dashboard/summary',headers=auth,params={'start_date':'2020-01-01'}).status_code==422


def test_message_publication_target_and_priority(api, connection):
    client, _, token = api
    auth = token('supervisor')
    add_reports(connection,5,datetime(2026,12,4,tzinfo=UTC))
    evaluate(api)
    alert_id=client.get('/api/v1/alerts',headers=auth).json()['items'][0]['id']
    manage='/api/v1/management/messages'
    public='/api/v1/prevention/messages'
    payload=dict(title='Simulation',content='Message fictif de démonstration, sans conseil médical.',syndrome_id=str(S),locality_ids=[str(L)],alert_id=alert_id)
    draft=client.post(manage,headers=auth,json=payload)
    assert draft.status_code==201,draft.text
    mid=draft.json()['id']
    def feed(locality=L):
        r=client.get(public,params={'locality_id':str(locality)})
        assert r.status_code==200,r.text
        return r.json()['items']
    assert feed()==[]
    assert client.patch(manage+'/'+mid,headers=auth,json={'status':'published'}).status_code==400
    assert client.patch('/api/v1/alerts/'+alert_id+'/status',headers=auth,json={'status':'validated','comment':'Simulation'}).status_code==200
    result=client.patch(manage+'/'+mid,headers=auth,json={'status':'published'})
    assert result.status_code==200,result.text
    assert result.json()['is_priority'] is True
    assert feed()[0]['is_priority'] is True and feed(OTHER)==[]
    general=client.post(manage,headers=auth,json={**payload,'alert_id':None,'status':'published'})
    assert general.status_code==201,general.text
    assert feed()[0]['id']==mid
    assert client.patch(manage+'/'+mid,headers=auth,json={'locality_ids':[str(OTHER)]}).status_code==403
    assert client.patch('/api/v1/alerts/'+alert_id+'/status',headers=auth,json={'status':'closed','comment':'Simulation'}).status_code==200
    assert all(not m['is_priority'] for m in feed())
    assert client.patch(manage+'/'+mid,headers=auth,json={'status':'archived'}).status_code==200
    assert all(m['id']!=mid for m in feed())
    assert client.get(manage,headers=auth).json()['total']==2

@pytest.mark.parametrize('role',[None,'asc','admin'])
def test_new_management_routes_require_supervisor(api,role):
    client,_,token=api
    auth=token(role) if role else {}
    for path in ('/dashboard/summary','/dashboard/timeseries','/dashboard/localities','/dashboard/syndromes','/management/messages'):
        assert client.get('/api/v1'+path,headers=auth).status_code==(401 if role is None else 403)
