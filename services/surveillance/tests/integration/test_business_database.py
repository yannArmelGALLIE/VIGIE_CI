from datetime import UTC, datetime
from decimal import Decimal
from uuid import UUID,uuid4
import os
import pytest
from alembic import command
from alembic.autogenerate import compare_metadata
from alembic.migration import MigrationContext
from sqlalchemy import inspect, select, text, update, delete
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session
from sqlalchemy.engine import make_url
from app.core.config import Settings
from app.core.database import build_engine
from app.core.migrations import include_name,include_object
from app.models import (Base,Report,Alert,AlertHistory,AlertSettings,AlertDetectionState,PreventionMessage,MessageLocality)

pytestmark=pytest.mark.integration
D=UUID('11111111-1111-4111-8111-111111111111')
L=UUID('22222222-2222-4222-8222-222222222222')
S=UUID('33333333-3333-4333-8333-333333333333')
U=UUID('44444444-4444-4444-8444-444444444444')


def test_missing_auth_stops_migration_without_creating_fixtures(integration_settings,migration_config,monkeypatch):
    url=os.environ.get('TEST_MISSING_AUTH_DATABASE_URL')
    if not url:
        pytest.skip('Base distincte sans Identity non configurée ; utiliser scripts.test_postgresql.')
    if make_url(url).database != 'vigie_ci_missing_auth_test':
        pytest.fail('Nom de base de test sans Auth invalide.')
    config=Settings(_env_file=None,app_env='test',surveillance_database_url=url,jwt_public_key_path=integration_settings.jwt_public_key_path)
    monkeypatch.setenv('SURVEILLANCE_DATABASE_URL',url)
    engine=build_engine(config)
    try:
        command.upgrade(migration_config,'0001_service_bootstrap')
        with pytest.raises(RuntimeError,match='Migration Auth manquante'):
            command.upgrade(migration_config,'head')
        inspector=inspect(engine)
        assert 'identity' not in inspector.get_schema_names()
        assert inspector.get_table_names(schema='surveillance')==['alembic_version_surveillance']
        with engine.connect() as c:
            assert c.scalar(text('SELECT version_num FROM surveillance.alembic_version_surveillance'))=='0001_service_bootstrap'
    finally:engine.dispose()


def report_values():
    return dict(syndrome_id=S,locality_id=L,onset_date=datetime.now(UTC).date(),age_group='25-44',sex='unspecified',household_count=1,severity_answers={'example':False},source='citizen',vigilance_level='low')


def alert_values():
    today=datetime.now(UTC).date()
    return dict(locality_id=L,syndrome_id=S,recent_count=18,reference_count=16,
        reference_average=Decimal('4'),threshold=Decimal('8'),multiplier_used=Decimal('2'),
        minimum_used=5,window_days_used=7,reference_periods_used=4,
        recent_start_date=today,recent_end_date=today,reference_start_date=today,reference_end_date=today)


def insert(connection, model, **values):
    return connection.execute(model.__table__.insert().values(**values).returning(*model.__table__.columns)).mappings().one()


def test_defaults_uuid_timestamps_and_orm_relations(connection):
    row=insert(connection,Report,**report_values())
    assert isinstance(row['id'],UUID) and row['created_at'].utcoffset().total_seconds()==0
    settings=insert(connection,AlertSettings,district_id=D)
    assert (settings['window_days'],settings['reference_periods'],settings['multiplier'],settings['minimum_reports'])==(7,4,Decimal(2),5)
    state=insert(connection,AlertDetectionState,locality_id=L,syndrome_id=S)
    assert state['above_threshold'] is False
    alert=insert(connection,Alert,**alert_values())
    assert alert['status']=='pending' and alert['closed_at'] is None
    history=insert(connection,AlertHistory,alert_id=alert['id'],new_status='pending',comment='Création automatique fictive')
    message=insert(connection,PreventionMessage,title='Fictif',content='Fictif',syndrome_id=S,created_by=U,alert_id=alert['id'])
    assert message['status']=='draft' and message['published_at'] is None
    insert(connection,MessageLocality,message_id=message['id'],locality_id=L)
    with Session(bind=connection,join_transaction_mode='create_savepoint') as session:
        loaded=session.get(Alert,alert['id'])
        assert loaded.history[0].id==history['id']
        assert loaded.messages[0].locality_links[0].locality_id==L


@pytest.mark.parametrize('field,value',[
 ('syndrome_id',uuid4()),('locality_id',uuid4()),('age_group','invalid'),('sex','invalid'),
 ('household_count',0),('vigilance_level','invalid'),('source','invalid'),
 ('reported_by',U),('source','asc'),('severity_answers',{'example':'true'}),
 ('severity_answers',[]),('household_count',None),
])
def test_report_constraints(connection,field,value):
    values=report_values();values[field]=value
    with pytest.raises(IntegrityError),connection.begin_nested():insert(connection,Report,**values)


@pytest.mark.parametrize('field,value',[
 ('district_id',uuid4()),('window_days',0),('window_days',10),('reference_periods',3),
 ('multiplier',0),('multiplier',Decimal('NaN')),('minimum_reports',0),('updated_by',uuid4()),
])
def test_settings_constraints(connection,field,value):
    values=dict(district_id=D);values[field]=value
    with pytest.raises(IntegrityError),connection.begin_nested():insert(connection,AlertSettings,**values)


@pytest.mark.parametrize('field,value',[
 ('status','invalid'),('locality_id',uuid4()),('syndrome_id',uuid4()),
 ('recent_count',-1),('reference_count',-1),('reference_average',Decimal('-1')),
 ('threshold',Decimal('-1')),('threshold',Decimal('NaN')),('multiplier_used',0),
 ('minimum_used',0),('window_days_used',0),('reference_periods_used',0),
])
def test_alert_constraints(connection,field,value):
    values=alert_values();values[field]=value
    with pytest.raises(IntegrityError),connection.begin_nested():insert(connection,Alert,**values)


def test_active_alert_uniqueness_and_terminal_episode(connection):
    alert=insert(connection,Alert,**alert_values())
    for status in ('pending','validated'):
        with pytest.raises(IntegrityError),connection.begin_nested():insert(connection,Alert,**alert_values(),status=status)
    connection.execute(update(Alert).where(Alert.id==alert['id']).values(status='rejected'))
    assert insert(connection,Alert,**alert_values())['id'] != alert['id']


def test_snapshot_and_append_only_history(connection):
    alert=insert(connection,Alert,**alert_values())
    history=insert(connection,AlertHistory,alert_id=alert['id'],new_status='pending',comment='Fictif')
    for statement in (
        update(Alert).where(Alert.id==alert['id']).values(threshold=9),
        update(AlertHistory).where(AlertHistory.id==history['id']).values(comment='Modifié'),
        delete(AlertHistory).where(AlertHistory.id==history['id']),
    ):
        with pytest.raises(IntegrityError),connection.begin_nested():connection.execute(statement)
    connection.execute(update(Alert).where(Alert.id==alert['id']).values(status='validated'))
    assert connection.scalar(select(Alert.threshold).where(Alert.id==alert['id']))==Decimal('8')


@pytest.mark.parametrize('extra',[{'previous_status':'pending','changed_by':U,'comment':' '},{'previous_status':'pending','changed_by':uuid4()},{'new_status':'invalid'},{'previous_status':'invalid'},{'alert_id':uuid4()},{'previous_status':'pending','changed_by':None},{'new_status':'validated'}])
def test_history_integrity(connection,extra):
    alert=insert(connection,Alert,**alert_values())
    values=dict(alert_id=alert['id'],new_status='pending',comment='Fictif');values.update(extra)
    with pytest.raises(IntegrityError),connection.begin_nested():insert(connection,AlertHistory,**values)


def test_human_history_requires_known_author(connection):
    alert=insert(connection,Alert,**alert_values())
    history=insert(connection,AlertHistory,alert_id=alert['id'],previous_status='pending',new_status='validated',changed_by=U,comment='Décision fictive')
    assert history['changed_by']==U


@pytest.mark.parametrize('extra',[{'status':'invalid'},{'status':'published'},{'created_by':uuid4()},{'published_by':uuid4()},{'syndrome_id':uuid4()},{'alert_id':uuid4()}])
def test_message_integrity(connection,extra):
    values=dict(title='Fictif',content='Fictif',syndrome_id=S,created_by=U);values.update(extra)
    with pytest.raises(IntegrityError),connection.begin_nested():insert(connection,PreventionMessage,**values)


def test_unique_settings_detection_state_and_message_localities(connection):
    insert(connection,AlertSettings,district_id=D)
    insert(connection,AlertDetectionState,locality_id=L,syndrome_id=S)
    message=insert(connection,PreventionMessage,title='Fictif',content='Fictif',syndrome_id=S,created_by=U,status='published',published_by=U,published_at=datetime.now(UTC))
    insert(connection,MessageLocality,message_id=message['id'],locality_id=L)
    for model,values in ((AlertSettings,dict(district_id=D)),(AlertDetectionState,dict(locality_id=L,syndrome_id=S)),(MessageLocality,dict(message_id=message['id'],locality_id=L)),(MessageLocality,dict(message_id=uuid4(),locality_id=L)),(MessageLocality,dict(message_id=message['id'],locality_id=uuid4()))):
        with pytest.raises(IntegrityError),connection.begin_nested():insert(connection,model,**values)
    with pytest.raises(IntegrityError),connection.begin_nested():connection.execute(delete(PreventionMessage).where(PreventionMessage.id==message['id']))


def test_models_match_migration_and_indexes(migrated_engine):
    with migrated_engine.connect() as c:
        ctx=MigrationContext.configure(c,opts=dict(include_schemas=True,include_name=include_name,include_object=include_object,version_table='alembic_version_surveillance',version_table_schema='surveillance',compare_type=True,compare_server_default=True))
        assert compare_metadata(ctx,Base.metadata)==[]
        inspector=inspect(c)
        unique=next(i for i in inspector.get_indexes('alerts',schema='surveillance') if i['name']=='uq_alerts_active_pair')
        assert unique['unique'] and 'pending' in str(unique['dialect_options'])
        assert all(f['options']['ondelete']=='RESTRICT' for table in ('reports','alerts','alert_history','alert_settings','alert_detection_state','prevention_messages','message_localities') for f in inspector.get_foreign_keys(table,schema='surveillance'))


def test_upgrade_downgrade_preserve_identity(migrated_engine,migration_config):
    inventory=text("SELECT c.relname,c.relkind,c.relowner,a.attname,a.atttypid,a.attnotnull FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace LEFT JOIN pg_attribute a ON a.attrelid=c.oid AND a.attnum>0 WHERE n.nspname='identity' ORDER BY 1,4")
    with migrated_engine.connect() as c:
        before=c.execute(inventory).all()
        rows=c.execute(text('SELECT * FROM identity.districts ORDER BY id')).all()
    command.downgrade(migration_config,'0001_service_bootstrap')
    assert inspect(migrated_engine).get_table_names(schema='surveillance')==['alembic_version_surveillance']
    command.upgrade(migration_config,'head')
    command.upgrade(migration_config,'head')
    with migrated_engine.connect() as c:
        assert c.execute(inventory).all()==before
        assert c.execute(text('SELECT * FROM identity.districts ORDER BY id')).all()==rows
        assert c.scalar(text('SELECT version_num FROM surveillance.alembic_version_surveillance'))=='0002_surveillance_data'
