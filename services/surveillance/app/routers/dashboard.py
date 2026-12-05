"""Agrégats du district : signalements, pas patients uniques."""
from datetime import UTC, date, datetime, time, timedelta
from typing import Annotated
from uuid import UUID
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select, func, Table, Column, MetaData, String, Date
from sqlalchemy.dialects.postgresql import UUID as PGUUID
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.core.security import UserContext, require_supervisor
from app.core.authorization import scoped_reports, scoped_alerts, check_filters
from app.models import Report, Alert
from app.schemas.common import StrictSchema
from app.routers.alerts import demo_headers
from fastapi import Request, Response
from app.services.detection_runner import reference_date

router = APIRouter(prefix='/dashboard', tags=['Tableau de bord'])
DB = Annotated[Session, Depends(get_db)]
Supervisor = Annotated[UserContext, Depends(require_supervisor)]
meta = MetaData()
localities = Table('localities', meta, Column('id', PGUUID(as_uuid=True)), Column('name', String), schema='identity')
syndromes = Table('syndromes', meta, Column('id', PGUUID(as_uuid=True)), Column('code', String), Column('name', String), schema='identity')

class Summary(StrictSchema):
    total_reports: int
    total_symptomatic_people_reported: int
    localities_count: int
    pending_alerts: int
    validated_alerts: int
    high_vigilance_reports: int

class Daily(StrictSchema):
    date: date
    reports_count: int

class LocalityRow(StrictSchema):
    locality_id: UUID
    name: str
    reports_count: int
    symptomatic_people_reported: int

class SyndromeRow(StrictSchema):
    syndrome_id: UUID
    code: str
    name: str
    reports_count: int


def date_range(start, end, today):
    end = end or today
    if end == date.max or (start is None and end.toordinal() <= 29):
        raise HTTPException(422)
    start = start or end - timedelta(days=29)
    if start > end or (end-start).days >= 366:
        raise HTTPException(422)
    return start, end


def filters(request: Request, response: Response, db: DB, user: Supervisor,
            locality_id: UUID | None = None, syndrome_id: UUID | None = None,
            start_date: date | None = None, end_date: date | None = None):
    demo_headers(request, response)
    start, end = date_range(start_date, end_date, reference_date(request.app.state.settings))
    check_filters(user, db, locality_id=locality_id)
    reports = scoped_reports(user)
    alerts = scoped_alerts(user)
    for report_col, alert_col, value in ((Report.locality_id, Alert.locality_id, locality_id), (Report.syndrome_id, Alert.syndrome_id, syndrome_id)):
        if value is not None:
            reports = reports.where(report_col == value)
            alerts = alerts.where(alert_col == value)
    reports = reports.where(Report.created_at >= datetime.combine(start,time.min,UTC),
                            Report.created_at < datetime.combine(end+timedelta(days=1),time.min,UTC))
    return reports.subquery(), alerts.subquery(), start, end

Scope = Annotated[tuple, Depends(filters)]

@router.get('/summary', response_model=Summary, description='Les KPI d’alertes actives ignorent les filtres de dates des signalements.')
def summary(db: DB, scope: Scope):
    r,a,_,_ = scope
    try:
        totals = db.execute(select(func.count(), func.coalesce(func.sum(r.c.household_count),0),
            func.count(func.distinct(r.c.locality_id)), func.count().filter(r.c.vigilance_level=='high')).select_from(r)).one()
        active = db.execute(select(func.count().filter(a.c.status=='pending'),
            func.count().filter(a.c.status=='validated')).select_from(a)).one()
        return Summary(total_reports=totals[0],total_symptomatic_people_reported=totals[1],
                       localities_count=totals[2],high_vigilance_reports=totals[3],pending_alerts=active[0],validated_alerts=active[1])
    except SQLAlchemyError:
        raise HTTPException(503) from None

@router.get('/timeseries', response_model=list[Daily])
def timeseries(db: DB, scope: Scope):
    r,_,start,end = scope
    day = func.timezone('UTC',r.c.created_at).cast(Date)
    try:
        counts = dict(db.execute(select(day,func.count()).select_from(r).group_by(day)).all())
        return [Daily(date=start+timedelta(days=i),reports_count=counts.get(start+timedelta(days=i),0)) for i in range((end-start).days+1)]
    except SQLAlchemyError:
        raise HTTPException(503) from None

@router.get('/localities', response_model=list[LocalityRow])
def locality_rows(db: DB, scope: Scope):
    r,_,_,_ = scope
    count = func.count().label('reports_count')
    try:
        rows = db.execute(select(r.c.locality_id,localities.c.name,count,func.sum(r.c.household_count).label('symptomatic_people_reported'))
            .select_from(r.join(localities,r.c.locality_id==localities.c.id)).group_by(r.c.locality_id,localities.c.name)
            .order_by(count.desc(),localities.c.name,r.c.locality_id)).mappings()
        return [LocalityRow.model_validate(dict(row)) for row in rows]
    except SQLAlchemyError:
        raise HTTPException(503) from None

@router.get('/syndromes', response_model=list[SyndromeRow])
def syndrome_rows(db: DB, scope: Scope):
    r,_,_,_ = scope
    count = func.count().label('reports_count')
    try:
        rows = db.execute(select(r.c.syndrome_id,syndromes.c.code,syndromes.c.name,count)
            .select_from(r.join(syndromes,r.c.syndrome_id==syndromes.c.id)).group_by(r.c.syndrome_id,syndromes.c.code,syndromes.c.name)
            .order_by(count.desc(),syndromes.c.name,r.c.syndrome_id)).mappings()
        return [SyndromeRow.model_validate(dict(row)) for row in rows]
    except SQLAlchemyError:
        raise HTTPException(503) from None
