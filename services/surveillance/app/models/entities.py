"""Modèles Surveillance ; aucun modèle propriétaire des données Identity."""
from uuid import uuid4

from sqlalchemy import (Boolean, CheckConstraint, Column, Date, DateTime,
                        ForeignKey, Index, Integer, Numeric, String, Table,
                        Text, UniqueConstraint, func, text)
from sqlalchemy.dialects.postgresql import JSONB, UUID
from sqlalchemy.orm import relationship

from app.models.base import Base

# Descripteurs de référence uniquement, jamais créés par les migrations.
# Ils permettent la résolution des FK sans importer le backend Auth ni ses secrets.
for name in ("users", "districts", "localities", "syndromes"):
    Table(name, Base.metadata, Column("id", UUID(as_uuid=True), primary_key=True),
          schema="identity", info={"external": True})


class Report(Base):
    __tablename__ = "reports"
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid4)
    syndrome_id = Column(UUID(as_uuid=True), ForeignKey("identity.syndromes.id", ondelete="RESTRICT"), nullable=False)
    locality_id = Column(UUID(as_uuid=True), ForeignKey("identity.localities.id", ondelete="RESTRICT"), nullable=False)
    onset_date = Column(Date, nullable=False)
    age_group = Column(String(20), nullable=False)
    sex = Column(String(20), nullable=False)
    household_count = Column(Integer, nullable=False)
    severity_answers = Column(JSONB, nullable=False)
    vigilance_level = Column(String(20), nullable=False)
    source = Column(String(20), nullable=False)
    reported_by = Column(UUID(as_uuid=True), ForeignKey("identity.users.id", ondelete="RESTRICT"), nullable=True)
    created_at = Column(DateTime(timezone=True), nullable=False, server_default=func.now())
    __table_args__ = (
        CheckConstraint("age_group IN ('0-4','5-14','15-24','25-44','45-64','65+')", name="age_group"),
        CheckConstraint("sex IN ('male','female','unspecified')", name="sex"),
        CheckConstraint("household_count >= 1", name="household_count"),
        CheckConstraint("vigilance_level IN ('low','moderate','high')", name="vigilance_level"),
        CheckConstraint("source IN ('citizen','asc')", name="source"),
        CheckConstraint("(source = 'citizen' AND reported_by IS NULL) OR (source = 'asc' AND reported_by IS NOT NULL)", name="source_reporter"),
        CheckConstraint("jsonb_typeof(severity_answers) = 'object' AND NOT jsonb_path_exists(severity_answers, '$.* ? (@.type() != \"boolean\")')", name="severity_booleans"),
        Index("ix_reports_locality_syndrome_created_at", "locality_id", "syndrome_id", "created_at"),
        Index("ix_reports_created_at", "created_at"),
    )


class Alert(Base):
    __tablename__ = "alerts"
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid4)
    locality_id = Column(UUID(as_uuid=True), ForeignKey("identity.localities.id", ondelete="RESTRICT"), nullable=False)
    syndrome_id = Column(UUID(as_uuid=True), ForeignKey("identity.syndromes.id", ondelete="RESTRICT"), nullable=False)
    status = Column(String(20), nullable=False, server_default="pending")
    recent_count = Column(Integer, nullable=False)
    reference_count = Column(Integer, nullable=False)
    reference_average = Column(Numeric(14, 4), nullable=False)
    threshold = Column(Numeric(14, 4), nullable=False)
    multiplier_used = Column(Numeric(8, 3), nullable=False)
    minimum_used = Column(Integer, nullable=False)
    window_days_used = Column(Integer, nullable=False)
    reference_periods_used = Column(Integer, nullable=False)
    recent_start_date = Column(Date, nullable=False)
    recent_end_date = Column(Date, nullable=False)
    reference_start_date = Column(Date, nullable=False)
    reference_end_date = Column(Date, nullable=False)
    detected_at = Column(DateTime(timezone=True), nullable=False, server_default=func.now())
    updated_at = Column(DateTime(timezone=True), nullable=False, server_default=func.now(), onupdate=func.now())
    closed_at = Column(DateTime(timezone=True), nullable=True)
    history = relationship("AlertHistory", back_populates="alert", passive_deletes="all")
    messages = relationship("PreventionMessage", back_populates="alert", passive_deletes="all")
    __table_args__ = (
        CheckConstraint("status IN ('pending','validated','rejected','closed')", name="status"),
        CheckConstraint("recent_count >= 0 AND reference_count >= 0", name="counts"),
        CheckConstraint("reference_average >= 0 AND threshold >= 0 AND reference_average <> 'NaN'::numeric AND threshold <> 'NaN'::numeric", name="statistics"),
        CheckConstraint("multiplier_used > 0 AND multiplier_used <> 'NaN'::numeric", name="multiplier"),
        CheckConstraint("minimum_used > 0 AND window_days_used > 0 AND reference_periods_used > 0", name="parameters"),
        Index("uq_alerts_active_pair", "locality_id", "syndrome_id", unique=True, postgresql_where=text("status IN ('pending','validated')")),
        Index("ix_alerts_locality_status", "locality_id", "status"),
    )


class AlertHistory(Base):
    __tablename__ = "alert_history"
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid4)
    alert_id = Column(UUID(as_uuid=True), ForeignKey("surveillance.alerts.id", ondelete="RESTRICT"), nullable=False)
    previous_status = Column(String(20), nullable=True)
    new_status = Column(String(20), nullable=False)
    comment = Column(Text, nullable=False)
    changed_by = Column(UUID(as_uuid=True), ForeignKey("identity.users.id", ondelete="RESTRICT"), nullable=True)
    created_at = Column(DateTime(timezone=True), nullable=False, server_default=func.now())
    alert = relationship("Alert", back_populates="history")
    __table_args__ = (
        CheckConstraint("previous_status IS NULL OR previous_status IN ('pending','validated','rejected','closed')", name="previous_status"),
        CheckConstraint("new_status IN ('pending','validated','rejected','closed')", name="new_status"),
        CheckConstraint("changed_by IS NULL OR length(btrim(comment)) > 0", name="human_comment"),
        CheckConstraint("(previous_status IS NULL AND new_status = 'pending' AND changed_by IS NULL) OR (previous_status IS NOT NULL AND changed_by IS NOT NULL)", name="decision_author"),
        Index("ix_alert_history_alert_created_at", "alert_id", "created_at"),
    )


class AlertSettings(Base):
    __tablename__ = "alert_settings"
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid4)
    district_id = Column(UUID(as_uuid=True), ForeignKey("identity.districts.id", ondelete="RESTRICT"), nullable=False, unique=True)
    window_days = Column(Integer, nullable=False, server_default="7")
    reference_periods = Column(Integer, nullable=False, server_default="4")
    multiplier = Column(Numeric(8, 3), nullable=False, server_default="2")
    minimum_reports = Column(Integer, nullable=False, server_default="5")
    updated_by = Column(UUID(as_uuid=True), ForeignKey("identity.users.id", ondelete="RESTRICT"), nullable=True)
    updated_at = Column(DateTime(timezone=True), nullable=False, server_default=func.now(), onupdate=func.now())
    __table_args__ = (
        CheckConstraint("window_days BETWEEN 1 AND 9", name="window_days"),
        CheckConstraint("reference_periods = 4", name="reference_periods"),
        CheckConstraint("multiplier > 0 AND multiplier <> 'NaN'::numeric", name="multiplier"),
        CheckConstraint("minimum_reports >= 1", name="minimum_reports"),
    )


class AlertDetectionState(Base):
    __tablename__ = "alert_detection_state"
    locality_id = Column(UUID(as_uuid=True), ForeignKey("identity.localities.id", ondelete="RESTRICT"), primary_key=True)
    syndrome_id = Column(UUID(as_uuid=True), ForeignKey("identity.syndromes.id", ondelete="RESTRICT"), primary_key=True)
    above_threshold = Column(Boolean, nullable=False, server_default=text("false"))
    last_evaluated_at = Column(DateTime(timezone=True), nullable=False, server_default=func.now())


class PreventionMessage(Base):
    __tablename__ = "prevention_messages"
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid4)
    title = Column(String(200), nullable=False)
    content = Column(Text, nullable=False)
    syndrome_id = Column(UUID(as_uuid=True), ForeignKey("identity.syndromes.id", ondelete="RESTRICT"), nullable=False)
    alert_id = Column(UUID(as_uuid=True), ForeignKey("surveillance.alerts.id", ondelete="RESTRICT"), nullable=True)
    source_url = Column(Text, nullable=True)
    published_by = Column(UUID(as_uuid=True), ForeignKey("identity.users.id", ondelete="RESTRICT"), nullable=True)
    created_by = Column(UUID(as_uuid=True), ForeignKey("identity.users.id", ondelete="RESTRICT"), nullable=False)
    status = Column(String(20), nullable=False, server_default="draft")
    published_at = Column(DateTime(timezone=True), nullable=True)
    created_at = Column(DateTime(timezone=True), nullable=False, server_default=func.now())
    updated_at = Column(DateTime(timezone=True), nullable=False, server_default=func.now(), onupdate=func.now())
    alert = relationship("Alert", back_populates="messages")
    locality_links = relationship("MessageLocality", back_populates="message", passive_deletes="all")
    __table_args__ = (
        CheckConstraint("status IN ('draft','published','archived')", name="status"),
        CheckConstraint("status <> 'published' OR (published_by IS NOT NULL AND published_at IS NOT NULL)", name="publication_author"),
    )


class MessageLocality(Base):
    __tablename__ = "message_localities"
    message_id = Column(UUID(as_uuid=True), ForeignKey("surveillance.prevention_messages.id", ondelete="RESTRICT"), primary_key=True)
    locality_id = Column(UUID(as_uuid=True), ForeignKey("identity.localities.id", ondelete="RESTRICT"), primary_key=True)
    message = relationship("PreventionMessage", back_populates="locality_links")
    __table_args__ = (Index("ix_message_localities_locality_message", "locality_id", "message_id"),)
