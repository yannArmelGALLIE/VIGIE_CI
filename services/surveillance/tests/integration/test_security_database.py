from uuid import UUID,uuid4
import pytest
from fastapi import HTTPException
from sqlalchemy import text
from sqlalchemy.orm import Session
from app.core.security import UserContext,verify_current_user
from app.core.authorization import (check_locality,check_filters,scoped_reports,scoped_alerts,scoped_messages,check_message_targets,get_report)
from app.models import Report,PreventionMessage,MessageLocality
from tests.integration.test_business_database import report_values,insert,D,L,U

pytestmark=pytest.mark.integration


def supervisor():
    return UserContext(id=U,username='test_supervisor',role='supervisor',district_id=D,locality_id=None)


def test_real_view_permissions_and_scope(connection):
    with Session(bind=connection,join_transaction_mode='create_savepoint') as db:
        user=supervisor()
        assert verify_current_user(user,db)==user
        assert db.scalar(text("SELECT has_column_privilege(current_user,'identity.users','password_hash','SELECT')")) is False
        check_locality(user,L,db)
        check_message_targets(user,[L],db)
        row=insert(connection,Report,**report_values())
        assert get_report(user,row['id'],db).id==row['id']
        outsider=user.model_copy(update={'district_id':uuid4()})
        assert db.scalars(scoped_reports(outsider)).all()==[]
        assert db.scalars(scoped_alerts(outsider)).all()==[]
        assert db.scalars(scoped_messages(outsider)).all()==[]
        with pytest.raises(HTTPException) as e:get_report(outsider,row['id'],db)
        assert e.value.status_code==404
        with pytest.raises(HTTPException) as e:verify_current_user(outsider,db)
        assert e.value.status_code==401


def test_asc_locality_scope(connection):
    with Session(bind=connection,join_transaction_mode='create_savepoint') as db:
        asc=UserContext(id=uuid4(),username='fictif',role='asc',district_id=D,locality_id=L)
        row=insert(connection,Report,**report_values())
        assert db.scalars(scoped_reports(asc)).one().id==row['id']
        other=asc.model_copy(update={'locality_id':uuid4()})
        assert db.scalars(scoped_reports(other)).all()==[]
        with pytest.raises(HTTPException) as e:check_locality(other,L,db)
        assert e.value.status_code==403


def test_message_scope_rejects_mixed_district_targets(connection):
    from tests.integration.test_business_database import S
    other=UUID('66666666-6666-4666-8666-666666666666')
    ids=[]
    for targets in ([L],[L,other],[other],[]):
        message=insert(connection,PreventionMessage,title='Fictif',content='Fictif',syndrome_id=S,created_by=U)
        ids.append(message['id'])
        for locality in targets:insert(connection,MessageLocality,message_id=message['id'],locality_id=locality)
    with Session(bind=connection,join_transaction_mode='create_savepoint') as db:
        assert [message.id for message in db.scalars(scoped_messages(supervisor()))]==[ids[0]]
        with pytest.raises(HTTPException) as error:check_message_targets(supervisor(),[L,other],db)
        assert error.value.status_code==403
