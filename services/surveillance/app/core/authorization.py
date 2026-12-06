"""Périmètres SQL imposés par le serveur, indépendamment des filtres client."""
from uuid import UUID
from fastapi import HTTPException
from sqlalchemy import Table, Column, MetaData, select, exists, and_, not_
from sqlalchemy.dialects.postgresql import UUID as PGUUID
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session
from app.core.security import UserContext
from app.models import Report, Alert, PreventionMessage, MessageLocality

# Métadonnées séparées de celles des migrations : lecture du référentiel uniquement.
localities = Table('localities', MetaData(),
    Column('id', PGUUID(as_uuid=True)), Column('district_id', PGUUID(as_uuid=True)), schema='identity')


def locality_scope(user: UserContext, locality_column):
    if user.role == 'asc':
        return locality_column == user.locality_id
    if user.role == 'supervisor':
        return locality_column.in_(select(localities.c.id).where(localities.c.district_id == user.district_id))
    raise HTTPException(403)


def scoped_reports(user: UserContext):
    return select(Report).where(locality_scope(user, Report.locality_id))


def scoped_alerts(user: UserContext):
    if user.role != 'supervisor':
        raise HTTPException(403)
    return select(Alert).where(locality_scope(user, Alert.locality_id))


def scoped_messages(user: UserContext):
    if user.role != 'supervisor':
        raise HTTPException(403)
    links = MessageLocality.__table__
    own = select(localities.c.id).where(localities.c.district_id == user.district_id)
    # Aucun message sans cible ou ciblant aussi un autre district n'est accessible.
    has_target = exists(select(1).where(links.c.message_id == PreventionMessage.id))
    outside = exists(select(1).where(links.c.message_id == PreventionMessage.id,
                                    links.c.locality_id.not_in(own)))
    return select(PreventionMessage).where(has_target, not_(outside))


def check_locality(user: UserContext, locality_id: UUID, db: Session, *, resource=False):
    status = 404 if resource else 403
    statement = select(localities.c.id).where(localities.c.id == locality_id,
                                             locality_scope(user, localities.c.id))
    try:
        found = db.execute(statement).scalar_one_or_none()
    except SQLAlchemyError:
        raise HTTPException(503) from None
    if found is None:
        raise HTTPException(status)


def check_filters(user: UserContext, db: Session, *, locality_id: UUID | None = None,
                  district_id: UUID | None = None):
    if user.role not in {'asc','supervisor'}:
        raise HTTPException(403)
    if district_id is not None and district_id != user.district_id:
        raise HTTPException(403)
    if locality_id is not None:
        check_locality(user, locality_id, db)


def check_message_targets(user: UserContext, locality_ids: list[UUID], db: Session):
    if user.role != 'supervisor':
        raise HTTPException(403)
    if not locality_ids:
        raise HTTPException(422)
    for locality_id in set(locality_ids):
        check_locality(user, locality_id, db)


def _scoped_resource(statement, id_column, resource_id: UUID, db: Session):
    """Recevoir un SELECT déjà borné par scoped_reports/alerts/messages."""
    try:
        resource = db.execute(statement.where(id_column == resource_id)).scalar_one_or_none()
    except SQLAlchemyError:
        raise HTTPException(503) from None
    if resource is None:
        raise HTTPException(404)
    return resource


def get_report(user: UserContext, resource_id: UUID, db: Session):
    return _scoped_resource(scoped_reports(user), Report.id, resource_id, db)


def get_alert(user: UserContext, resource_id: UUID, db: Session):
    return _scoped_resource(scoped_alerts(user), Alert.id, resource_id, db)


def get_message(user: UserContext, resource_id: UUID, db: Session):
    return _scoped_resource(scoped_messages(user), PreventionMessage.id, resource_id, db)
