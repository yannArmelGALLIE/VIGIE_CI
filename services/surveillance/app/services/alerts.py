from datetime import UTC, datetime
from fastapi import HTTPException
from sqlalchemy import select, text
from app.core.authorization import scoped_alerts
from app.models import Alert, AlertHistory
from app.schemas.business import AlertResponse, AlertMetrics, EntityReference
from app.services.detection import lock_district


def alert_response(db, alert):
    locality = db.execute(text('SELECT id,name FROM identity.localities WHERE id=:id'),{'id':alert.locality_id}).mappings().one()
    syndrome = db.execute(text('SELECT id,name FROM identity.syndromes WHERE id=:id'),{'id':alert.syndrome_id}).mappings().one()
    return AlertResponse(id=alert.id,locality=EntityReference(**locality),syndrome=EntityReference(**syndrome),
        status=alert.status,metrics=AlertMetrics.from_alert(alert),detected_at=alert.detected_at)


def change_status(db,user,alert_id,data):
    lock_district(db,user.district_id)
    alert = db.scalars(scoped_alerts(user).where(Alert.id==alert_id).with_for_update().execution_options(populate_existing=True)).one_or_none()
    if alert is None:
        raise HTTPException(404)
    allowed={('pending','validated'),('pending','rejected'),('validated','closed')}
    if (alert.status,data.status) not in allowed:
        raise HTTPException(409)
    previous=alert.status
    alert.status=data.status
    alert.updated_at=datetime.now(UTC)
    if data.status=='closed':alert.closed_at=alert.updated_at
    db.add(AlertHistory(alert_id=alert.id,previous_status=previous,new_status=data.status,
        comment=data.comment,changed_by=user.id))
    db.flush()
    return alert_response(db,alert)
