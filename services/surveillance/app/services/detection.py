"""P-O4 : calcul exact, transaction fournie par l'appelant, aucune dépendance réseau."""
from datetime import UTC, date, datetime, time, timedelta
from decimal import Decimal
import hashlib
from uuid import uuid4
from sqlalchemy import select, func, text, union
from sqlalchemy.dialects.postgresql import insert
from app.core.authorization import localities
from app.models import Report, Alert, AlertHistory, AlertSettings, AlertDetectionState


def windows(as_of: date, window_days: int):
    if not 1 <= window_days <= 9:
        raise ValueError('Fenêtre hors contrat.')
    end = datetime.combine(as_of, time.min, UTC)
    recent = end - timedelta(days=window_days)
    reference = end - timedelta(days=5*window_days)
    return reference, recent, end


def statistics(recent_count: int, reference_count: int, multiplier: Decimal, minimum_reports: int):
    average = Decimal(reference_count) / Decimal(4)
    threshold = max(Decimal(minimum_reports), multiplier * average)
    return average, threshold, Decimal(recent_count) >= threshold


def lock_district(db, district_id):
    # Clé stable interprocessus ; une collision ne fait que sérialiser davantage.
    key = int.from_bytes(hashlib.sha256(('vigie-detection:'+str(district_id)).encode()).digest()[:8], 'big', signed=True)
    db.execute(text('SELECT pg_advisory_xact_lock(:key)'), {'key':key})


def district_settings(db, district_id):
    # Appeler sous lock_district. La lecture initiale matérialise les défauts une fois.
    db.execute(insert(AlertSettings).values(id=uuid4(),district_id=district_id).on_conflict_do_nothing(index_elements=['district_id']))
    return db.scalars(select(AlertSettings).where(AlertSettings.district_id==district_id).execution_options(populate_existing=True)).one()


def evaluate_pair(db, locality_id, syndrome_id, settings, as_of):
    reference_start, recent_start, end = windows(as_of, settings.window_days)
    db.execute(insert(AlertDetectionState).values(locality_id=locality_id,syndrome_id=syndrome_id).on_conflict_do_nothing())
    state = db.scalars(select(AlertDetectionState).where(
        AlertDetectionState.locality_id==locality_id, AlertDetectionState.syndrome_id==syndrome_id
    ).with_for_update().execution_options(populate_existing=True)).one()
    # Les deux COUNT portent sur le même snapshot de requête ; jours vides inclus par /4.
    recent, reference = db.execute(select(
        func.count().filter(Report.created_at >= recent_start),
        func.count().filter(Report.created_at < recent_start)
    ).where(Report.locality_id==locality_id,Report.syndrome_id==syndrome_id,
            Report.created_at>=reference_start,Report.created_at<end)).one()
    average, threshold, above = statistics(recent,reference,settings.multiplier,settings.minimum_reports)
    active = db.scalar(select(Alert.id).where(Alert.locality_id==locality_id,Alert.syndrome_id==syndrome_id,
                                            Alert.status.in_(['pending','validated'])).limit(1))
    created = False
    if above and not state.above_threshold and active is None:
        alert = Alert(locality_id=locality_id,syndrome_id=syndrome_id,status='pending',
            recent_count=recent,reference_count=reference,reference_average=average,threshold=threshold,
            multiplier_used=settings.multiplier,minimum_used=settings.minimum_reports,
            window_days_used=settings.window_days,reference_periods_used=4,
            recent_start_date=recent_start.date(),recent_end_date=(end-timedelta(days=1)).date(),
            reference_start_date=reference_start.date(),reference_end_date=(recent_start-timedelta(days=1)).date())
        db.add(alert);db.flush()
        db.add(AlertHistory(alert_id=alert.id,previous_status=None,new_status='pending',
            comment='Franchissement du seuil statistique ; signal à examiner, pas un diagnostic.',changed_by=None))
        created = True
    # Un retour sous le seuil réarme, mais ne clôture jamais l'alerte active.
    state.above_threshold = above
    state.last_evaluated_at = datetime.now(UTC)
    db.flush()
    return created


def evaluate_district(db, district_id, as_of):
    lock_district(db,district_id)
    settings = district_settings(db,district_id)
    own = select(localities.c.id).where(localities.c.district_id==district_id)
    # Inclure les états sans signalement récent pour permettre le réarmement.
    pairs = db.execute(union(
        select(Report.locality_id,Report.syndrome_id).where(Report.locality_id.in_(own)),
        select(AlertDetectionState.locality_id,AlertDetectionState.syndrome_id).where(AlertDetectionState.locality_id.in_(own))
    ).order_by('locality_id','syndrome_id')).all()
    created = sum(evaluate_pair(db,l,s,settings,as_of) for l,s in pairs)
    return dict(evaluated_pairs=len(pairs),created_alerts=created,evaluated_at=datetime.now(UTC))
