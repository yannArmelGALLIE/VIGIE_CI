"""Tables métier Surveillance ; Identity doit déjà exister.

DDL PostgreSQL figé dans cette révision, indépendant des futurs modèles.
"""
from alembic import op, context
import sqlalchemy as sa

revision = "0002_surveillance_data"
down_revision = "0001_service_bootstrap"
branch_labels = None
depends_on = None


def upgrade():
    if not context.is_offline_mode():
        connection = op.get_bind()
        for name in ("users", "districts", "localities", "syndromes"):
            exists = connection.execute(sa.text("SELECT to_regclass(:name)"), {"name": "identity." + name}).scalar()
            if exists is None:
                raise RuntimeError("Migration Auth manquante : identity." + name)
    op.execute("""
CREATE TABLE surveillance.alert_detection_state (
    locality_id UUID NOT NULL, 
    syndrome_id UUID NOT NULL, 
    above_threshold BOOLEAN DEFAULT false NOT NULL, 
    last_evaluated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
    CONSTRAINT pk_alert_detection_state PRIMARY KEY (locality_id, syndrome_id), 
    CONSTRAINT fk_alert_detection_state_locality_id_localities FOREIGN KEY(locality_id) REFERENCES identity.localities (id) ON DELETE RESTRICT, 
    CONSTRAINT fk_alert_detection_state_syndrome_id_syndromes FOREIGN KEY(syndrome_id) REFERENCES identity.syndromes (id) ON DELETE RESTRICT
)
""")
    op.execute("""
CREATE TABLE surveillance.alert_settings (
    id UUID NOT NULL, 
    district_id UUID NOT NULL, 
    window_days INTEGER DEFAULT '7' NOT NULL, 
    reference_periods INTEGER DEFAULT '4' NOT NULL, 
    multiplier NUMERIC(8, 3) DEFAULT '2' NOT NULL, 
    minimum_reports INTEGER DEFAULT '5' NOT NULL, 
    updated_by UUID, 
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
    CONSTRAINT pk_alert_settings PRIMARY KEY (id), 
    CONSTRAINT ck_alert_settings_window_days CHECK (window_days BETWEEN 1 AND 9), 
    CONSTRAINT ck_alert_settings_reference_periods CHECK (reference_periods = 4), 
    CONSTRAINT ck_alert_settings_multiplier CHECK (multiplier > 0 AND multiplier <> 'NaN'::numeric), 
    CONSTRAINT ck_alert_settings_minimum_reports CHECK (minimum_reports >= 1), 
    CONSTRAINT uq_alert_settings_district_id UNIQUE (district_id), 
    CONSTRAINT fk_alert_settings_district_id_districts FOREIGN KEY(district_id) REFERENCES identity.districts (id) ON DELETE RESTRICT, 
    CONSTRAINT fk_alert_settings_updated_by_users FOREIGN KEY(updated_by) REFERENCES identity.users (id) ON DELETE RESTRICT
)
""")
    op.execute("""
CREATE TABLE surveillance.alerts (
    id UUID NOT NULL, 
    locality_id UUID NOT NULL, 
    syndrome_id UUID NOT NULL, 
    status VARCHAR(20) DEFAULT 'pending' NOT NULL, 
    recent_count INTEGER NOT NULL, 
    reference_count INTEGER NOT NULL, 
    reference_average NUMERIC(14, 4) NOT NULL, 
    threshold NUMERIC(14, 4) NOT NULL, 
    multiplier_used NUMERIC(8, 3) NOT NULL, 
    minimum_used INTEGER NOT NULL, 
    window_days_used INTEGER NOT NULL, 
    reference_periods_used INTEGER NOT NULL, 
    recent_start_date DATE NOT NULL, 
    recent_end_date DATE NOT NULL, 
    reference_start_date DATE NOT NULL, 
    reference_end_date DATE NOT NULL, 
    detected_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
    closed_at TIMESTAMP WITH TIME ZONE, 
    CONSTRAINT pk_alerts PRIMARY KEY (id), 
    CONSTRAINT ck_alerts_status CHECK (status IN ('pending','validated','rejected','closed')), 
    CONSTRAINT ck_alerts_counts CHECK (recent_count >= 0 AND reference_count >= 0), 
    CONSTRAINT ck_alerts_statistics CHECK (reference_average >= 0 AND threshold >= 0 AND reference_average <> 'NaN'::numeric AND threshold <> 'NaN'::numeric), 
    CONSTRAINT ck_alerts_multiplier CHECK (multiplier_used > 0 AND multiplier_used <> 'NaN'::numeric), 
    CONSTRAINT ck_alerts_parameters CHECK (minimum_used > 0 AND window_days_used > 0 AND reference_periods_used > 0), 
    CONSTRAINT fk_alerts_locality_id_localities FOREIGN KEY(locality_id) REFERENCES identity.localities (id) ON DELETE RESTRICT, 
    CONSTRAINT fk_alerts_syndrome_id_syndromes FOREIGN KEY(syndrome_id) REFERENCES identity.syndromes (id) ON DELETE RESTRICT
)
""")
    op.execute("""
CREATE TABLE surveillance.reports (
    id UUID NOT NULL, 
    syndrome_id UUID NOT NULL, 
    locality_id UUID NOT NULL, 
    onset_date DATE NOT NULL, 
    age_group VARCHAR(20) NOT NULL, 
    sex VARCHAR(20) NOT NULL, 
    household_count INTEGER NOT NULL, 
    severity_answers JSONB NOT NULL, 
    vigilance_level VARCHAR(20) NOT NULL, 
    source VARCHAR(20) NOT NULL, 
    reported_by UUID, 
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
    CONSTRAINT pk_reports PRIMARY KEY (id), 
    CONSTRAINT ck_reports_age_group CHECK (age_group IN ('0-4','5-14','15-24','25-44','45-64','65+')), 
    CONSTRAINT ck_reports_sex CHECK (sex IN ('male','female','unspecified')), 
    CONSTRAINT ck_reports_household_count CHECK (household_count >= 1), 
    CONSTRAINT ck_reports_vigilance_level CHECK (vigilance_level IN ('low','moderate','high')), 
    CONSTRAINT ck_reports_source CHECK (source IN ('citizen','asc')), 
    CONSTRAINT ck_reports_source_reporter CHECK ((source = 'citizen' AND reported_by IS NULL) OR (source = 'asc' AND reported_by IS NOT NULL)), 
    CONSTRAINT ck_reports_severity_booleans CHECK (jsonb_typeof(severity_answers) = 'object' AND NOT jsonb_path_exists(severity_answers, '$.* ? (@.type() != "boolean")')), 
    CONSTRAINT fk_reports_syndrome_id_syndromes FOREIGN KEY(syndrome_id) REFERENCES identity.syndromes (id) ON DELETE RESTRICT, 
    CONSTRAINT fk_reports_locality_id_localities FOREIGN KEY(locality_id) REFERENCES identity.localities (id) ON DELETE RESTRICT, 
    CONSTRAINT fk_reports_reported_by_users FOREIGN KEY(reported_by) REFERENCES identity.users (id) ON DELETE RESTRICT
)
""")
    op.execute("""
CREATE TABLE surveillance.alert_history (
    id UUID NOT NULL, 
    alert_id UUID NOT NULL, 
    previous_status VARCHAR(20), 
    new_status VARCHAR(20) NOT NULL, 
    comment TEXT NOT NULL, 
    changed_by UUID, 
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
    CONSTRAINT pk_alert_history PRIMARY KEY (id), 
    CONSTRAINT ck_alert_history_previous_status CHECK (previous_status IS NULL OR previous_status IN ('pending','validated','rejected','closed')), 
    CONSTRAINT ck_alert_history_new_status CHECK (new_status IN ('pending','validated','rejected','closed')), 
    CONSTRAINT ck_alert_history_human_comment CHECK (changed_by IS NULL OR length(btrim(comment)) > 0), 
    CONSTRAINT ck_alert_history_decision_author CHECK ((previous_status IS NULL AND new_status = 'pending' AND changed_by IS NULL) OR (previous_status IS NOT NULL AND changed_by IS NOT NULL)), 
    CONSTRAINT fk_alert_history_alert_id_alerts FOREIGN KEY(alert_id) REFERENCES surveillance.alerts (id) ON DELETE RESTRICT, 
    CONSTRAINT fk_alert_history_changed_by_users FOREIGN KEY(changed_by) REFERENCES identity.users (id) ON DELETE RESTRICT
)
""")
    op.execute("""
CREATE TABLE surveillance.prevention_messages (
    id UUID NOT NULL, 
    title VARCHAR(200) NOT NULL, 
    content TEXT NOT NULL, 
    syndrome_id UUID NOT NULL, 
    alert_id UUID, 
    source_url TEXT, 
    published_by UUID, 
    created_by UUID NOT NULL, 
    status VARCHAR(20) DEFAULT 'draft' NOT NULL, 
    published_at TIMESTAMP WITH TIME ZONE, 
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
    CONSTRAINT pk_prevention_messages PRIMARY KEY (id), 
    CONSTRAINT ck_prevention_messages_status CHECK (status IN ('draft','published','archived')), 
    CONSTRAINT ck_prevention_messages_publication_author CHECK (status <> 'published' OR (published_by IS NOT NULL AND published_at IS NOT NULL)), 
    CONSTRAINT fk_prevention_messages_syndrome_id_syndromes FOREIGN KEY(syndrome_id) REFERENCES identity.syndromes (id) ON DELETE RESTRICT, 
    CONSTRAINT fk_prevention_messages_alert_id_alerts FOREIGN KEY(alert_id) REFERENCES surveillance.alerts (id) ON DELETE RESTRICT, 
    CONSTRAINT fk_prevention_messages_published_by_users FOREIGN KEY(published_by) REFERENCES identity.users (id) ON DELETE RESTRICT, 
    CONSTRAINT fk_prevention_messages_created_by_users FOREIGN KEY(created_by) REFERENCES identity.users (id) ON DELETE RESTRICT
)
""")
    op.execute("""
CREATE TABLE surveillance.message_localities (
    message_id UUID NOT NULL, 
    locality_id UUID NOT NULL, 
    CONSTRAINT pk_message_localities PRIMARY KEY (message_id, locality_id), 
    CONSTRAINT fk_message_localities_message_id_prevention_messages FOREIGN KEY(message_id) REFERENCES surveillance.prevention_messages (id) ON DELETE RESTRICT, 
    CONSTRAINT fk_message_localities_locality_id_localities FOREIGN KEY(locality_id) REFERENCES identity.localities (id) ON DELETE RESTRICT
)
""")
    op.execute("""
CREATE INDEX ix_alerts_locality_status ON surveillance.alerts (locality_id, status)
""")
    op.execute("""
CREATE UNIQUE INDEX uq_alerts_active_pair ON surveillance.alerts (locality_id, syndrome_id) WHERE status IN ('pending','validated')
""")
    op.execute("""
CREATE INDEX ix_reports_created_at ON surveillance.reports (created_at)
""")
    op.execute("""
CREATE INDEX ix_reports_locality_syndrome_created_at ON surveillance.reports (locality_id, syndrome_id, created_at)
""")
    op.execute("""
CREATE INDEX ix_alert_history_alert_created_at ON surveillance.alert_history (alert_id, created_at)
""")
    op.execute("""
CREATE INDEX ix_message_localities_locality_message ON surveillance.message_localities (locality_id, message_id)
""")
    op.execute("""
CREATE FUNCTION surveillance.protect_alert_snapshot() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF ROW(OLD.locality_id, OLD.syndrome_id, OLD.recent_count, OLD.reference_count, OLD.reference_average, OLD.threshold, OLD.multiplier_used, OLD.minimum_used, OLD.window_days_used, OLD.reference_periods_used, OLD.recent_start_date, OLD.recent_end_date, OLD.reference_start_date, OLD.reference_end_date, OLD.detected_at) IS DISTINCT FROM ROW(NEW.locality_id, NEW.syndrome_id, NEW.recent_count, NEW.reference_count, NEW.reference_average, NEW.threshold, NEW.multiplier_used, NEW.minimum_used, NEW.window_days_used, NEW.reference_periods_used, NEW.recent_start_date, NEW.recent_end_date, NEW.reference_start_date, NEW.reference_end_date, NEW.detected_at) THEN
  RAISE EXCEPTION 'Alert snapshot is immutable' USING ERRCODE = '23514';
 END IF;
 RETURN NEW;
END; $$
""")
    op.execute("""
CREATE TRIGGER protect_alert_snapshot BEFORE UPDATE ON surveillance.alerts
FOR EACH ROW EXECUTE FUNCTION surveillance.protect_alert_snapshot()
""")
    op.execute("""
CREATE FUNCTION surveillance.protect_alert_history() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 RAISE EXCEPTION 'Alert history is append-only' USING ERRCODE = '23514';
END; $$
""")
    op.execute("""
CREATE TRIGGER protect_alert_history BEFORE UPDATE OR DELETE ON surveillance.alert_history
FOR EACH ROW EXECUTE FUNCTION surveillance.protect_alert_history()
""")


def downgrade():
    op.execute('DROP TRIGGER protect_alert_history ON surveillance.alert_history')
    op.execute('DROP FUNCTION surveillance.protect_alert_history()')
    op.execute('DROP TRIGGER protect_alert_snapshot ON surveillance.alerts')
    op.execute('DROP FUNCTION surveillance.protect_alert_snapshot()')
    op.drop_table('message_localities', schema="surveillance")
    op.drop_table('prevention_messages', schema="surveillance")
    op.drop_table('alert_history', schema="surveillance")
    op.drop_table('reports', schema="surveillance")
    op.drop_table('alerts', schema="surveillance")
    op.drop_table('alert_settings', schema="surveillance")
    op.drop_table('alert_detection_state', schema="surveillance")
