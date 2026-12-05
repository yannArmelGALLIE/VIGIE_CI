from datetime import date
from uuid import UUID
import pytest
from fastapi import HTTPException
from sqlalchemy import select
from sqlalchemy.dialects import postgresql
from app.routers.dashboard import date_range, router as dashboard
from app.routers.messages import priority, Message, Link, router as messages

pytestmark=pytest.mark.unit


def test_default_dates_and_inclusive_limit():
    assert date_range(None,None,date(2026,12,5))==(date(2026,11,6),date(2026,12,5))
    assert date_range(date(2024,1,1),date(2024,12,31),date(2026,12,5))==(date(2024,1,1),date(2024,12,31))

@pytest.mark.parametrize('start,end',[(date(2026,12,5),date(2026,12,4)),(date(2024,1,1),date(2025,1,1)),(None,date.max),(None,date.min)])
def test_invalid_dates(start,end):
    with pytest.raises(HTTPException) as e: date_range(start,end,date(2026,12,5))
    assert e.value.status_code==422


def test_priority_sql_is_correlated():
    p=priority(UUID(int=1))
    stmt=select(Message,p.label('is_priority')).join(Link,Link.message_id==Message.id)
    sql=str(stmt.compile(dialect=postgresql.dialect()))
    assert 'FROM surveillance.alerts \nWHERE' in sql
    assert 'surveillance.alerts.locality_id' in sql


def test_router_inventory():
    assert len(dashboard.routes)==4 and len(messages.routes)==4
