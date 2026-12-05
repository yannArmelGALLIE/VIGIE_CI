from datetime import UTC, date, datetime, time, timedelta
from typing import Annotated
from uuid import UUID
from fastapi import APIRouter, Depends, HTTPException, Query, Request, Response
from sqlalchemy import select, func
from sqlalchemy.exc import SQLAlchemyError, IntegrityError
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.core.security import UserContext, require_supervisor
from app.core.authorization import scoped_alerts, get_alert, check_filters
from app.models import Alert, AlertHistory
from app.schemas.business import (AlertResponse, AlertHistoryResponse, AlertStatusUpdate,
    AlertStatus, AlertSettingsUpdate, AlertSettingsResponse, Page, NonnegativeCount, UTCTimestamp)
from app.schemas.common import StrictSchema
from app.services.alerts import alert_response, change_status
from app.services.detection import evaluate_district, lock_district, district_settings
from app.services.detection_runner import reference_date

router=APIRouter(tags=['Alertes et paramètres'])
DB=Annotated[Session,Depends(get_db)]
Supervisor=Annotated[UserContext,Depends(require_supervisor)]

class EvaluationResponse(StrictSchema):
    evaluated_pairs: NonnegativeCount
    created_alerts: NonnegativeCount
    evaluated_at: UTCTimestamp


def demo_headers(request,response):
    if request.app.state.settings.detection_demo_as_of:
        response.headers['X-Detection-Mode']='simulation-fictive'
        response.headers['X-Detection-As-Of']=str(reference_date(request.app.state.settings))

@router.post('/alerts/evaluate',response_model=EvaluationResponse,description='Superviseur : évalue uniquement son district. Aucun district/date reçu du client.')
def evaluate(request: Request,response: Response,db: DB,user: Supervisor):
    demo_headers(request,response)
    try:
        result=evaluate_district(db,user.district_id,reference_date(request.app.state.settings))
        db.commit()
        return result
    except SQLAlchemyError:
        db.rollback();raise HTTPException(503) from None

@router.get('/alerts',response_model=Page[AlertResponse],description='Superviseur, district imposé. Dates inclusives UTC sur detected_at.')
def alerts(request: Request,response: Response,db: DB,user: Supervisor,page: Annotated[int,Query(ge=1)]=1,
    page_size: Annotated[int,Query(ge=1,le=100)]=20,status: AlertStatus|None=None,
    locality_id: UUID|None=None,syndrome_id: UUID|None=None,start_date: date|None=None,end_date: date|None=None):
    demo_headers(request,response)
    if (start_date and end_date and start_date>end_date) or end_date==date.max:raise HTTPException(422)
    check_filters(user,db,locality_id=locality_id)
    statement=scoped_alerts(user)
    for col,val in ((Alert.status,status),(Alert.locality_id,locality_id),(Alert.syndrome_id,syndrome_id)):
        if val is not None:statement=statement.where(col==val)
    if start_date:statement=statement.where(Alert.detected_at>=datetime.combine(start_date,time.min,UTC))
    if end_date:statement=statement.where(Alert.detected_at<datetime.combine(end_date+timedelta(days=1),time.min,UTC))
    try:
        total=db.scalar(select(func.count()).select_from(statement.subquery()))
        rows=db.scalars(statement.order_by(Alert.detected_at.desc(),Alert.id.desc()).offset((page-1)*page_size).limit(page_size)).all()
        return Page[AlertResponse](items=[alert_response(db,a) for a in rows],total=total,page=page,page_size=page_size,total_pages=(total+page_size-1)//page_size)
    except SQLAlchemyError:raise HTTPException(503) from None

@router.get('/alerts/{id}',response_model=AlertResponse)
def detail(id: UUID,request: Request,response: Response,db: DB,user: Supervisor):
    demo_headers(request,response)
    try:return alert_response(db,get_alert(user,id,db))
    except SQLAlchemyError:raise HTTPException(503) from None

@router.patch('/alerts/{id}/status',response_model=AlertResponse,description='Superviseur : pending → validated/rejected ; validated → closed. Commentaire obligatoire, auteur serveur.')
def transition(id: UUID,data: AlertStatusUpdate,request: Request,response: Response,db: DB,user: Supervisor):
    demo_headers(request,response)
    try:
        result=change_status(db,user,id,data)
        db.commit()
        return result
    except IntegrityError:
        db.rollback();raise HTTPException(409) from None
    except SQLAlchemyError:
        db.rollback();raise HTTPException(503) from None
    except HTTPException:
        db.rollback();raise

@router.get('/alerts/{id}/history',response_model=Page[AlertHistoryResponse])
def history(id: UUID,request: Request,response: Response,db: DB,user: Supervisor,page: Annotated[int,Query(ge=1)]=1,page_size: Annotated[int,Query(ge=1,le=100)]=20):
    demo_headers(request,response)
    get_alert(user,id,db)
    try:
        statement=select(AlertHistory).where(AlertHistory.alert_id==id,
            AlertHistory.alert_id.in_(scoped_alerts(user).with_only_columns(Alert.id)))
        total=db.scalar(select(func.count()).select_from(statement.subquery()))
        rows=db.scalars(statement.order_by(AlertHistory.created_at.desc(),AlertHistory.id.desc()).offset((page-1)*page_size).limit(page_size)).all()
        return Page[AlertHistoryResponse](items=rows,total=total,page=page,page_size=page_size,total_pages=(total+page_size-1)//page_size)
    except SQLAlchemyError:raise HTTPException(503) from None

@router.get('/alert-settings',response_model=AlertSettingsResponse,description='Superviseur : défauts du district matérialisés à la première lecture.')
def get_settings(request: Request,response: Response,db: DB,user: Supervisor):
    demo_headers(request,response)
    try:
        lock_district(db,user.district_id)
        result=AlertSettingsResponse.model_validate(district_settings(db,user.district_id))
        db.commit()
        return result
    except SQLAlchemyError:
        db.rollback();raise HTTPException(503) from None

@router.put('/alert-settings',response_model=AlertSettingsResponse,description='Superviseur : remplacement et réévaluation atomiques de son district ; snapshots antérieurs préservés.')
def put_settings(data: AlertSettingsUpdate,request: Request,response: Response,db: DB,user: Supervisor):
    demo_headers(request,response)
    try:
        lock_district(db,user.district_id)
        settings=district_settings(db,user.district_id)
        for key,value in data.model_dump().items():setattr(settings,key,value)
        settings.updated_by=user.id;settings.updated_at=datetime.now(UTC)
        db.flush()
        evaluate_district(db,user.district_id,reference_date(request.app.state.settings))
        result=AlertSettingsResponse.model_validate(settings)
        db.commit()
        return result
    except SQLAlchemyError:
        db.rollback();raise HTTPException(503) from None
