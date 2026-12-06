import time
from uuid import uuid4
from unittest.mock import MagicMock
import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.hazmat.primitives import serialization
from fastapi import Depends, HTTPException
from fastapi.testclient import TestClient
from sqlalchemy.exc import OperationalError
from app.core.security import (decode_user, verify_current_user, optional_user,
    required_user, require_supervisor, optional_reporter, UserContext)
from app.core.authorization import check_filters, check_locality, scoped_reports, scoped_alerts, scoped_messages
from app.core.database import get_db
from app.main import create_app

pytestmark=pytest.mark.unit


@pytest.fixture
def signing(settings,tmp_path):
    key=rsa.generate_private_key(public_exponent=65537,key_size=2048)
    path=tmp_path/'test-public.pem'
    path.write_bytes(key.public_key().public_bytes(serialization.Encoding.PEM,serialization.PublicFormat.SubjectPublicKeyInfo))
    config=settings.model_copy(update={'jwt_public_key_path':path})
    return key,config


def payload(role='supervisor'):
    now=int(time.time())
    return dict(sub=str(uuid4()),username='fictif',role=role,
        district_id=str(uuid4()) if role!='admin' else None,
        locality_id=str(uuid4()) if role=='asc' else None,
        iss='vigie-ci-auth',aud='vigie-ci-api',iat=now,exp=now+3600)


@pytest.mark.parametrize('role',['asc','supervisor','admin'])
def test_valid_roles(signing,role):
    key,settings=signing
    assert decode_user(jwt.encode(payload(role),key,algorithm='RS256'),settings).role==role


@pytest.mark.parametrize('claim',list(payload()))
def test_required_claims(signing,claim):
    key,settings=signing;p=payload();p.pop(claim)
    with pytest.raises(HTTPException) as e:decode_user(jwt.encode(p,key,algorithm='RS256'),settings)
    assert e.value.status_code==401


@pytest.mark.parametrize('changes',[
 {'exp':1},{'iat':int(time.time())+1000},{'iss':'wrong'},{'aud':'wrong'},
 {'aud':['vigie-ci-api']},{'sub':'invalid'},{'district_id':'invalid'},
 {'role':'citizen'},{'username':''},{'iat':True},{'exp':'9999999999'},
 {'district_id':None},{'locality_id':str(uuid4())},
 {'role':'asc','locality_id':None},{'role':'admin'},
])
def test_invalid_claims(signing,changes):
    key,settings=signing;p=payload();p.update(changes)
    with pytest.raises(HTTPException) as e:decode_user(jwt.encode(p,key,algorithm='RS256'),settings)
    assert e.value.status_code==401


@pytest.mark.parametrize('algorithm',['HS256','none','RS512','wrong_signature'])
def test_invalid_signature_and_algorithms(signing,algorithm):
    key,settings=signing
    if algorithm=='wrong_signature':key=rsa.generate_private_key(public_exponent=65537,key_size=2048);algorithm='RS256'
    if algorithm=='HS256':key='test-only-symmetric-key-not-a-production-secret'
    if algorithm=='none':key=None
    with pytest.raises(HTTPException) as e:decode_user(jwt.encode(payload(),key,algorithm=algorithm),settings)
    assert e.value.status_code==401


def user_and_db(signing):
    key,settings=signing;p=payload()
    user=decode_user(jwt.encode(p,key,algorithm='RS256'),settings)
    db=MagicMock()
    row=dict(id=user.id,role=user.role,district_id=user.district_id,locality_id=user.locality_id,is_active=True)
    db.execute.return_value.mappings.return_value.one_or_none.return_value=row
    return user,db,row


@pytest.mark.parametrize('change',[None,{'is_active':False},{'role':'admin'},{'district_id':uuid4()},{'locality_id':uuid4()}])
def test_stale_inactive_missing_accounts(signing,change):
    user,db,row=user_and_db(signing)
    db.execute.return_value.mappings.return_value.one_or_none.return_value=None if change is None else {**row,**change}
    with pytest.raises(HTTPException) as e:verify_current_user(user,db)
    assert e.value.status_code==401


def test_account_unavailable_and_no_hash_access(signing):
    user,db,row=user_and_db(signing)
    assert verify_current_user(user,db)==user
    sql=str(db.execute.call_args.args[0])
    assert 'identity.user_access' in sql and 'password' not in sql and 'SELECT *' not in sql
    db.execute.side_effect=OperationalError('secret',{},Exception('secret'))
    with pytest.raises(HTTPException) as e:verify_current_user(user,db)
    assert e.value.status_code==503


def test_asc_current_locality_must_match_district(signing):
    key,settings=signing
    user=decode_user(jwt.encode(payload('asc'),key,algorithm='RS256'),settings)
    db=MagicMock()
    db.execute.return_value.mappings.return_value.one_or_none.return_value=dict(id=user.id,role=user.role,district_id=user.district_id,locality_id=user.locality_id,is_active=True)
    db.execute.return_value.scalar_one_or_none.return_value=user.district_id
    assert verify_current_user(user,db)==user
    db.execute.return_value.scalar_one_or_none.return_value=uuid4()
    with pytest.raises(HTTPException) as error:verify_current_user(user,db)
    assert error.value.status_code==401


def test_http_dependencies_and_standard_errors(signing,caplog):
    key,settings=signing;application=create_app(settings);db=MagicMock()
    application.dependency_overrides[get_db]=lambda:db
    @application.get('/test/optional')
    def optional(user=Depends(optional_user)):return {'anonymous':user is None}
    @application.get('/test/required')
    def required(user=Depends(required_user)):return {'role':user.role}
    @application.get('/test/supervisor')
    def supervisor(user=Depends(require_supervisor)):return {'role':user.role}
    @application.get('/test/reporter')
    def reporter(user=Depends(optional_reporter)):return {'anonymous':user is None}
    with TestClient(application) as client:
        assert client.get('/test/optional').json()=={'anonymous':True}
        assert client.get('/test/required').status_code==401
        for header in ('','Basic abc','Bearer','Bearer sensitive-marker','Bearer a b'):
            response=client.get('/test/optional',headers={'Authorization':header})
            assert response.status_code==401
            assert response.headers['www-authenticate']=='Bearer'
            assert response.json()['error']['code']=='UNAUTHORIZED'
            assert 'sensitive-marker' not in response.text
        p=payload('admin');token=jwt.encode(p,key,algorithm='RS256')
        user=decode_user(token,settings)
        db.execute.return_value.mappings.return_value.one_or_none.return_value=dict(id=user.id,role='admin',district_id=None,locality_id=None,is_active=True)
        headers={'Authorization':'Bearer '+token}
        assert client.get('/test/required',headers=headers).status_code==200
        assert client.get('/test/supervisor',headers=headers).status_code==403
        assert client.get('/test/reporter',headers=headers).status_code==403
        db.execute.side_effect=OperationalError('sensitive-marker',{},Exception('sensitive-marker'))
        assert client.get('/test/required',headers=headers).status_code==503
    assert 'sensitive-marker' not in caplog.text and token not in caplog.text


def test_geo_restrictions_and_admin_denial(signing):
    user,db,row=user_and_db(signing)
    with pytest.raises(HTTPException) as e:check_filters(user,db,district_id=uuid4())
    assert e.value.status_code==403
    db.execute.return_value.scalar_one_or_none.return_value=None
    for resource,code in ((False,403),(True,404)):
        with pytest.raises(HTTPException) as e:check_locality(user,uuid4(),db,resource=resource)
        assert e.value.status_code==code
    admin=UserContext(id=uuid4(),username='fictif',role='admin',district_id=None,locality_id=None)
    for fn in (scoped_reports,scoped_alerts,scoped_messages):
        with pytest.raises(HTTPException) as e:fn(admin)
        assert e.value.status_code==403
