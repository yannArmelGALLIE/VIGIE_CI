"""Transactions de signalement ; référentiels Identity en lecture seule."""
import logging
from app.core.logging import LOGGER_NAME
from fastapi import HTTPException
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError, SQLAlchemyError
from app.models import Report
from app.core.authorization import check_locality
from app.services.orientation import DISCLAIMER
from app.schemas.business import ReportCreatedResponse, OrientationResponse


def create_report(data, user, db, orientation, after_commit=None):
    if user is not None:
        check_locality(user, data.locality_id, db)
    try:
        locality = db.execute(text('SELECT id FROM identity.localities WHERE id=:id AND is_active'), {'id':data.locality_id}).scalar_one_or_none()
        syndrome = db.execute(text('SELECT code FROM identity.syndromes WHERE id=:id AND is_active'), {'id':data.syndrome_id}).scalar_one_or_none()
        if locality is None or syndrome is None:
            raise HTTPException(422)
        level, message = orientation.evaluate(syndrome, data.severity_answers, data.age_group)
        report = Report(**data.model_dump(), source='asc' if user else 'citizen',
                        reported_by=user.id if user else None, vigilance_level=level)
        db.add(report)
        db.flush()
        response = ReportCreatedResponse(id=report.id, source=report.source,
            vigilance_level=report.vigilance_level, created_at=report.created_at,
            orientation=OrientationResponse(message=message, disclaimer=DISCLAIMER))
        db.commit()

    except IntegrityError:
        db.rollback()
        raise HTTPException(422) from None
    except SQLAlchemyError:
        db.rollback()
        raise HTTPException(503) from None
    except HTTPException:
        db.rollback()
        raise

    # Hors gestion d'erreurs transactionnelles : le signalement est déjà committé.
    try:
        if after_commit is not None:after_commit()
    except Exception:
        logging.getLogger(LOGGER_NAME).warning('detection_notification_failed_retry_periodic')
    return response
