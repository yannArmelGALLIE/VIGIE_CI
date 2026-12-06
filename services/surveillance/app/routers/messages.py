"""Messages saisis par le superviseur ; aucun contenu médical généré."""
from datetime import UTC, datetime
from typing import Annotated
from uuid import UUID
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import select, func, text, delete, exists
from sqlalchemy.exc import SQLAlchemyError, IntegrityError
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.core.security import UserContext, require_supervisor
from app.core.authorization import scoped_messages, check_filters, check_message_targets, get_alert
from app.models import PreventionMessage as Message, MessageLocality as Link, Alert
from app.schemas.business import MessageCreate, MessageUpdate, PublicMessageResponse, ManagementMessageResponse, MessageStatus, Page
from app.services.detection import lock_district

router = APIRouter(tags=['Prévention'])
DB = Annotated[Session, Depends(get_db)]
Supervisor = Annotated[UserContext, Depends(require_supervisor)]
PageNo = Annotated[int, Query(ge=1)]
PageSize = Annotated[int, Query(ge=1,le=100)]


def target_ids(db, message_id):
    return list(db.scalars(select(Link.locality_id).where(Link.message_id==message_id).order_by(Link.locality_id)))


def priority(locality_id=None):
    conditions = [Alert.id==Message.alert_id, Alert.status=='validated', Message.status=='published']
    if locality_id is not None:
        conditions.append(Alert.locality_id==locality_id)
    return exists(select(1).where(*conditions))


def public_fields(m):
    return {key:getattr(m,key) for key in ('id','title','content','syndrome_id','alert_id','source_url','published_at')}


def management(db,m):
    fields=public_fields(m)
    fields.update({key:getattr(m,key) for key in ('status','created_at','updated_at','created_by','published_by')})
    fields['locality_ids']=target_ids(db,m.id)
    fields['is_priority']=bool(db.scalar(select(priority()).select_from(Message).where(Message.id==m.id)))
    return ManagementMessageResponse(**fields)


def validate_message(db,user,syndrome_id,targets,alert_id,status):
    check_message_targets(user,targets,db)
    if db.execute(text('SELECT id FROM identity.syndromes WHERE id=:id AND is_active'),{'id':syndrome_id}).scalar_one_or_none() is None:
        raise HTTPException(422)
    for locality in targets:
        if db.execute(text('SELECT id FROM identity.localities WHERE id=:id AND is_active'),{'id':locality}).scalar_one_or_none() is None:
            raise HTTPException(422)
    if alert_id is not None:
        alert = get_alert(user,alert_id,db)
        if alert.syndrome_id!=syndrome_id or alert.locality_id not in targets:
            raise HTTPException(400)
        if status=='published' and alert.status not in ('validated','closed'):
            raise HTTPException(400)


def paginate(db, statement, page, size):
    total=db.scalar(select(func.count()).select_from(statement.order_by(None).subquery()))
    return total, statement.offset((page-1)*size).limit(size)

@router.get('/prevention/messages',response_model=Page[PublicMessageResponse])
def public_messages(locality_id: UUID, db: DB, page: PageNo=1,page_size: PageSize=20):
    try:
        if db.execute(text('SELECT id FROM identity.localities WHERE id=:id AND is_active'),{'id':locality_id}).scalar_one_or_none() is None:
            raise HTTPException(404)
        p=priority(locality_id)
        stmt=select(Message,p.label('is_priority')).join(Link,Link.message_id==Message.id).where(Link.locality_id==locality_id,Message.status=='published').order_by(p.desc(),Message.published_at.desc(),Message.id.desc())
        total,stmt=paginate(db,stmt,page,page_size)
        items=[PublicMessageResponse(**public_fields(m),is_priority=is_priority) for m,is_priority in db.execute(stmt)]
        return Page[PublicMessageResponse](items=items,total=total,page=page,page_size=page_size,total_pages=(total+page_size-1)//page_size)
    except SQLAlchemyError:
        raise HTTPException(503) from None

@router.get('/management/messages',response_model=Page[ManagementMessageResponse])
def list_messages(db: DB,user: Supervisor,page: PageNo=1,page_size: PageSize=20,status: MessageStatus|None=None,syndrome_id: UUID|None=None,locality_id: UUID|None=None):
    check_filters(user,db,locality_id=locality_id)
    try:
        stmt=scoped_messages(user)
        if status is not None: stmt=stmt.where(Message.status==status)
        if syndrome_id is not None: stmt=stmt.where(Message.syndrome_id==syndrome_id)
        if locality_id is not None: stmt=stmt.where(exists(select(1).where(Link.message_id==Message.id,Link.locality_id==locality_id)))
        total,stmt=paginate(db,stmt.order_by(Message.created_at.desc(),Message.id.desc()),page,page_size)
        return Page[ManagementMessageResponse](items=[management(db,m) for m in db.scalars(stmt)],total=total,page=page,page_size=page_size,total_pages=(total+page_size-1)//page_size)
    except SQLAlchemyError:
        raise HTTPException(503) from None

@router.post('/management/messages',response_model=ManagementMessageResponse,status_code=201)
def create_message(data: MessageCreate,db: DB,user: Supervisor):
    try:
        lock_district(db,user.district_id)
        validate_message(db,user,data.syndrome_id,data.locality_ids,data.alert_id,data.status)
        m=Message(**data.model_dump(exclude={'locality_ids'}),created_by=user.id)
        if m.status=='published': m.published_by=user.id; m.published_at=datetime.now(UTC)
        db.add(m); db.flush()
        db.add_all([Link(message_id=m.id,locality_id=id) for id in data.locality_ids]); db.flush()
        result=management(db,m); db.commit(); return result
    except HTTPException:
        db.rollback(); raise
    except IntegrityError:
        db.rollback(); raise HTTPException(409) from None
    except SQLAlchemyError:
        db.rollback(); raise HTTPException(503) from None

@router.patch('/management/messages/{id}',response_model=ManagementMessageResponse)
def update_message(id: UUID,data: MessageUpdate,db: DB,user: Supervisor):
    try:
        lock_district(db,user.district_id)
        m=db.scalars(scoped_messages(user).where(Message.id==id).with_for_update()).one_or_none()
        if m is None: raise HTTPException(404)
        changes=data.model_dump(exclude_unset=True)
        targets=changes.pop('locality_ids',None)
        old_targets=target_ids(db,id)
        validate_message(db,user,changes.get('syndrome_id',m.syndrome_id),targets if targets is not None else old_targets,changes.get('alert_id',m.alert_id),changes.get('status',m.status))
        for key,value in changes.items(): setattr(m,key,value)
        if changes or targets is not None:
            now=datetime.now(UTC); m.updated_at=now
            if m.status=='published': m.published_by=user.id; m.published_at=now
        if targets is not None:
            for old in set(old_targets)-set(targets): db.execute(delete(Link).where(Link.message_id==id,Link.locality_id==old))
            db.add_all([Link(message_id=id,locality_id=new) for new in set(targets)-set(old_targets)])
        db.flush(); result=management(db,m); db.commit(); return result
    except HTTPException:
        db.rollback(); raise
    except IntegrityError:
        db.rollback(); raise HTTPException(409) from None
    except SQLAlchemyError:
        db.rollback(); raise HTTPException(503) from None
