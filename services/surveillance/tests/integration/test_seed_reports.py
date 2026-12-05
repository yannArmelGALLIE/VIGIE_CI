from datetime import date, timedelta
import json
from uuid import UUID
import pytest
from sqlalchemy import select, func, text
from sqlalchemy.orm import Session
from app.models import Report,Alert
from scripts.seed_reports import references,generate,persist,summary

pytestmark=pytest.mark.integration
AS_OF=date(2026,12,5)

@pytest.mark.parametrize('count',[300,400])
def test_seed_dataset_and_idempotent_database(connection,count):
    with Session(bind=connection,join_transaction_mode='create_savepoint') as db:
        refs=references(db,demo_asc_ids=[UUID('00000000-0000-0000-0000-000000000301')])
        loc,synd,outbreak,authors=refs
        rows=generate(*refs,count=count,as_of=AS_OF)
        assert rows==generate(*refs,count=count,as_of=AS_OF)
        info=summary(rows,synd,outbreak,AS_OF,'acute_diarrhea')
        assert info['total']==count and info['localities']>=8
        assert len({r['created_at'].date() for r in rows})==45
        assert info['weekly_counts']==[3,5,4,4,18]
        assert info['reference_average']==4 and info['expected_threshold']==8
        assert set(info['sources'])=={'asc','citizen'}
        assert all(r['onset_date']<=r['created_at'].date() for r in rows)
        assert persist(db,rows,outbreak['id'],synd['acute_diarrhea'],AS_OF)==count
        assert db.scalar(select(func.count()).select_from(Report))==0
        assert persist(db,rows,outbreak['id'],synd['acute_diarrhea'],AS_OF,dry_run=False)==count
        db.commit()
        assert persist(db,rows,outbreak['id'],synd['acute_diarrhea'],AS_OF,dry_run=False)==0
        db.commit()
        assert db.scalar(select(func.count()).select_from(Report))==count
        assert db.scalar(select(func.count()).select_from(Alert))==0
        # Comptage PostgreSQL réel, distinct du calcul Python de la synthèse.
        counts=[]
        for first in (35,28,21,14,7):
            counts.append(db.scalar(text("SELECT count(*) FROM surveillance.reports WHERE locality_id=:l AND syndrome_id=:s AND (created_at AT TIME ZONE 'UTC')::date BETWEEN :a AND :b"),dict(l=outbreak['id'],s=synd['acute_diarrhea'],a=AS_OF-timedelta(days=first),b=AS_OF-timedelta(days=first-6))))
        assert counts==[3,5,4,4,18]
        modified=generate(*refs,count=count,as_of=AS_OF,seed=43)
        with pytest.raises(ValueError,match='Dataset existant différent'):persist(db,modified,outbreak['id'],synd['acute_diarrhea'],AS_OF,dry_run=False)
        assert db.scalar(select(func.count()).select_from(Report))==count
        if count==400:print('DATASET_SUMMARY '+json.dumps(info))

def test_seed_rejects_invalid_references_and_count(connection):
    with Session(bind=connection) as db:
        refs=references(db)
        assert not refs[-1]
        for count in (0,299):
            with pytest.raises(ValueError):generate(*refs,count=count,as_of=AS_OF)
        with pytest.raises(ValueError):references(db,locality_id=UUID(int=999))
        with pytest.raises(ValueError):references(db,demo_asc_ids=[UUID(int=999)])

def test_seed_preserves_foreign_rows_and_rejects_contaminated_pair(connection):
    from uuid import uuid4
    with Session(bind=connection,join_transaction_mode='create_savepoint') as db:
        refs=references(db);loc,synd,outbreak,authors=refs
        rows=generate(*refs,as_of=AS_OF)
        foreign={**rows[0],'id':uuid4()}
        db.add(Report(**foreign));db.flush()
        with pytest.raises(ValueError,match='étrangères'):persist(db,rows,outbreak['id'],synd['acute_diarrhea'],AS_OF,dry_run=False)
        assert db.scalar(select(func.count()).select_from(Report))==1


def test_seed_cli_read_only_apply_and_repeat(migrated_engine,integration_settings):
    import os, subprocess, sys
    from uuid import uuid5
    from sqlalchemy import delete
    from scripts.seed_reports import NAMESPACE
    from app.core.config import SERVICE_ROOT
    env=os.environ.copy()
    env.update(SURVEILLANCE_DATABASE_URL=integration_settings.surveillance_database_url.get_secret_value(),
        JWT_PUBLIC_KEY_PATH=str(integration_settings.jwt_public_key_path),APP_ENV='test',PYTHONIOENCODING='utf-8')
    command=[sys.executable,'-m','scripts.seed_reports','--as-of','2026-12-05','--demo-asc-id','00000000-0000-0000-0000-000000000301']
    def run(*args):
        result=subprocess.run(command+list(args),cwd=SERVICE_ROOT,env=env,capture_output=True,text=True,encoding='utf-8',timeout=30)
        assert result.returncode==0,result.stderr
        return json.loads(result.stdout)
    try:
        with migrated_engine.connect() as db:
            before=db.execute(text('SELECT id,name FROM identity.localities ORDER BY id')).all()
            assert db.scalar(select(func.count()).select_from(Report))==0
        preview=run('--dry-run')
        with migrated_engine.connect() as db:assert db.scalar(select(func.count()).select_from(Report))==0
        applied=run('--apply')
        repeated=run('--apply')
        assert preview['new_rows']==applied['new_rows']==400 and repeated['new_rows']==0
        assert repeated['weekly_counts']==[3,5,4,4,18]
        with migrated_engine.connect() as db:
            assert db.scalar(select(func.count()).select_from(Report))==400
            assert db.execute(text('SELECT id,name FROM identity.localities ORDER BY id')).all()==before
        # Conserver la preuve de synthèse dans la capture JUnit, sans identifiants de connexion.
        print('DATASET_CLI_SUMMARY '+json.dumps(applied,ensure_ascii=False))
        smaller=subprocess.run(command+['--count','300','--apply'],cwd=SERVICE_ROOT,env=env,capture_output=True,text=True,encoding='utf-8',timeout=30)
        assert smaller.returncode!=0 and 'plus grand' in smaller.stderr
    finally:
        # Nettoyage exclusivement du cluster éphémère, jamais de la base principale.
        with migrated_engine.begin() as db:
            db.execute(delete(Report).where(Report.id.in_([uuid5(NAMESPACE,str(i)) for i in range(400)])))
