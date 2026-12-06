from datetime import UTC, date, datetime, time, timedelta
from typing import Annotated
from uuid import UUID
from fastapi import APIRouter, Depends, HTTPException, Query, Request
from sqlalchemy import func, select
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.core.security import UserContext, optional_reporter, require_roles
from app.core.authorization import scoped_reports, check_filters, get_report
from app.models import Report
from app.schemas.business import (ReportCreate, ReportCreatedResponse, ReportResponse,
    Page, ReportSource, VigilanceLevel)
from app.services.orientation import OrientationEngine, get_orientation
from app.services.reports import create_report

router = APIRouter(prefix='/reports', tags=['Signalements'])
DB = Annotated[Session, Depends(get_db)]
Reader = Annotated[UserContext, Depends(require_roles('asc','supervisor'))]

@router.post('', status_code=201, response_model=ReportCreatedResponse,
    description='Citoyen anonyme ou ASC de la localité. Orientation approuvée requise ; sinon 503 sans insertion.')
def post_report(data: ReportCreate, request: Request, db: DB,
    user: Annotated[UserContext | None, Depends(optional_reporter)],
    orientation: Annotated[OrientationEngine, Depends(get_orientation)]):
    return create_report(data, user, db, orientation, request.app.state.detection.request_evaluation)

@router.get('', response_model=Page[ReportResponse], description='ASC : sa localité. Superviseur : son district. Dates inclusives UTC sur created_at.')
def list_reports(db: DB, user: Reader,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(ge=1, le=100)] = 20,
    locality_id: UUID | None = None, syndrome_id: UUID | None = None,
    start_date: date | None = None, end_date: date | None = None,
    vigilance_level: VigilanceLevel | None = None, source: ReportSource | None = None):
    if start_date and end_date and start_date > end_date:
        raise HTTPException(422)
    if end_date == date.max:
        raise HTTPException(422)
    check_filters(user, db, locality_id=locality_id)
    statement = scoped_reports(user)
    for column, value in ((Report.locality_id,locality_id),(Report.syndrome_id,syndrome_id),
                           (Report.vigilance_level,vigilance_level),(Report.source,source)):
        if value is not None:
            statement = statement.where(column == value)
    if start_date:
        statement = statement.where(Report.created_at >= datetime.combine(start_date,time.min,UTC))
    if end_date:
        statement = statement.where(Report.created_at < datetime.combine(end_date+timedelta(days=1),time.min,UTC))
    try:
        total = db.scalar(select(func.count()).select_from(statement.subquery()))
        items = db.scalars(statement.order_by(Report.created_at.desc(),Report.id.desc()).offset((page-1)*page_size).limit(page_size)).all()
        return Page[ReportResponse](items=items,total=total,page=page,page_size=page_size,total_pages=(total+page_size-1)//page_size)
    except SQLAlchemyError:
        raise HTTPException(503) from None

@router.get('/{id}', response_model=ReportResponse, description='404 si absent ou hors périmètre ASC/superviseur.')
def detail_report(id: UUID, db: DB, user: Reader):
    return get_report(user, id, db)
