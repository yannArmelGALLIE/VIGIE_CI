"""Données entièrement fictives ; aucune règle clinique, aucun objet Identity créé."""
import argparse
from collections import Counter
from datetime import UTC, date, datetime, time, timedelta
import json
import random
from uuid import UUID, uuid5
from sqlalchemy import select, text
from sqlalchemy.orm import Session
from app.core.config import Settings
from app.core.database import build_engine
from app.models import Report
from app.schemas.business import AgeGroup, Sex

NAMESPACE = UUID('e8fd2d3c-ecf6-4d9c-9d72-9c6b95c053fb')
CODES = ('acute_diarrhea','fever_cough','fever_only','fever_rash')


def references(db, locality_id=None, syndrome_code='acute_diarrhea', demo_asc_ids=()):
    localities = db.execute(text('SELECT id,name,district_id FROM identity.localities WHERE is_active ORDER BY id')).mappings().all()
    syndromes = db.execute(text('SELECT id,code FROM identity.syndromes WHERE is_active ORDER BY code')).mappings().all()
    syndromes = {s['code']:s['id'] for s in syndromes if s['code'] in CODES}
    if len(localities) < 8 or set(syndromes) != set(CODES):
        raise ValueError('Il faut au moins 8 localités actives et les 4 syndromes contractuels.')
    candidates = [l for l in localities if l['id']==locality_id] if locality_id else [l for l in localities if l['name'].casefold()=='bouaké']
    if len(candidates)!=1 or syndrome_code not in syndromes:
        raise ValueError('Foyer ambigu ou absent : préciser --outbreak-locality-id et un syndrome actif.')
    # Seuls les comptes fictifs explicitement fournis sont employés ; jamais tous les utilisateurs.
    authors = {}
    for id in sorted(set(demo_asc_ids),key=str):
        row = db.execute(text("SELECT id,locality_id,district_id FROM identity.user_access WHERE id=:id AND role='asc' AND is_active"),{'id':id}).mappings().one_or_none()
        if row is None or not any(l['id']==row['locality_id'] and l['district_id']==row['district_id'] for l in localities):
            raise ValueError('Compte ASC de démonstration invalide.')
        authors.setdefault(row['locality_id'],row['id'])
    return localities, syndromes, candidates[0], authors


def generate(localities, syndromes, outbreak, authors, *, count=400, seed=42, as_of=None, syndrome_code='acute_diarrhea'):
    as_of = as_of or datetime.now(UTC).date()
    if count < 300 or as_of > datetime.now(UTC).date() or as_of < date(1900,1,1):
        raise ValueError('Minimum 300 ; date de référence non future et >=1900.')
    rng = random.Random(seed)
    localities = sorted(localities,key=lambda l:(l['id'] != outbreak['id'], l['id'] not in authors, str(l['id'])))[:8]
    if len(localities)<8 or set(syndromes)!=set(CODES):
        raise ValueError('Référentiels insuffisants.')
    # Bornes inclusives, aucun autre enregistrement ne touche ce couple.
    schedule=[]
    for first,n in ((35,3),(28,5),(21,4),(14,4),(7,18)):
        schedule.extend((outbreak,syndrome_code,first-(i%7)) for i in range(n))
    for i in range(count-len(schedule)):
        locality=localities[i%len(localities)]
        code=CODES[(i//len(localities))%4]
        if locality['id']==outbreak['id'] and code==syndrome_code:
            code=next(c for c in CODES if c!=syndrome_code)
        schedule.append((locality,code,1+i%45))
    rows=[]
    for i,(locality,code,days) in enumerate(schedule):
        created=datetime.combine(as_of-timedelta(days=days),time(12),UTC)
        author=authors.get(locality['id']) if (i//len(localities))%2==0 else None
        rows.append(dict(id=uuid5(NAMESPACE,str(i)),locality_id=locality['id'],syndrome_id=syndromes[code],
            onset_date=created.date()-timedelta(days=rng.randrange(4)),
            age_group=list(AgeGroup)[i%6].value,sex=list(Sex)[i%3].value,
            household_count=rng.randint(1,5),severity_answers={},
            # Valeurs synthétiques de démo, pas le résultat d'un questionnaire médical.
            vigilance_level=('low','moderate','high')[i%3],source='asc' if author else 'citizen',
            reported_by=author,created_at=created))
    return rows


def summary(rows, syndromes, outbreak, as_of, syndrome_code):
    inverse={v:k for k,v in syndromes.items()}
    pair=[r for r in rows if r['locality_id']==outbreak['id'] and r['syndrome_id']==syndromes[syndrome_code]]
    windows=[sum(as_of-timedelta(days=first)<=r['created_at'].date()<=as_of-timedelta(days=first-6) for r in pair) for first in (35,28,21,14,7)]
    average=sum(windows[:4])/4
    return dict(total=len(rows),localities=len({r['locality_id'] for r in rows}),
        start_date=min(r['created_at'].date() for r in rows).isoformat(),end_date=max(r['created_at'].date() for r in rows).isoformat(),
        syndromes=dict(Counter(inverse[r['syndrome_id']] for r in rows)),sources=dict(Counter(r['source'] for r in rows)),
        outbreak_locality_id=str(outbreak['id']),outbreak_locality_name=outbreak['name'],outbreak_syndrome=syndrome_code,
        weekly_counts=windows,reference_average=average,recent_count=windows[-1],expected_threshold=max(5,2*average))


def persist(db, rows, outbreak_id, syndrome_id, as_of, *, dry_run=True):
    # Verrou pris uniquement en insertion : sérialise seeds et écritures reports.
    if not dry_run:
        db.execute(text('LOCK TABLE surveillance.reports IN SHARE ROW EXCLUSIVE MODE'))
    if db.get(Report, uuid5(NAMESPACE,str(len(rows)))) is not None:
        raise ValueError('Dataset existant plus grand : aucune suppression automatique.')
    expected={r['id']:r for r in rows}
    existing=db.scalars(select(Report).where(Report.id.in_(expected))).all()
    for row in existing:
        if any(getattr(row,k)!=v for k,v in expected[row.id].items()):
            raise ValueError('Dataset existant différent : utiliser une autre base de démonstration, aucune suppression automatique.')
    pair=db.scalars(select(Report).where(Report.locality_id==outbreak_id,Report.syndrome_id==syndrome_id,
        Report.created_at>=datetime.combine(as_of-timedelta(days=45),time.min,UTC),
        Report.created_at<datetime.combine(as_of,time.min,UTC))).all()
    if any(r.id not in expected for r in pair):
        raise ValueError('Le couple contient déjà des données étrangères au seed : effectifs exacts impossibles.')
    present={r.id for r in existing}
    missing=[r for r in rows if r['id'] not in present]
    if not dry_run:
        db.add_all(Report(**r) for r in missing)
        db.flush()
    return len(missing)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--count',type=int,default=400)
    parser.add_argument('--seed',type=int,default=42)
    parser.add_argument('--as-of',type=date.fromisoformat,default=datetime.now(UTC).date())
    parser.add_argument('--outbreak-locality-id',type=UUID)
    parser.add_argument('--outbreak-syndrome',choices=CODES,default='acute_diarrhea')
    parser.add_argument('--demo-asc-id',type=UUID,action='append',default=[],help='ID explicitement certifié fictif ; répétable.')
    mode=parser.add_mutually_exclusive_group()
    mode.add_argument('--dry-run',action='store_true',help='Défaut : lecture seule.')
    mode.add_argument('--apply',action='store_true',help='Insérer dans la base configurée, après autorisation de son propriétaire.')
    args=parser.parse_args()
    engine=None
    try:
        engine=build_engine(Settings())
        with Session(engine) as db, db.begin():
            if not args.apply:
                db.execute(text('SET TRANSACTION READ ONLY'))
            loc,synd,outbreak,authors=references(db,args.outbreak_locality_id,args.outbreak_syndrome,args.demo_asc_id)
            rows=generate(loc,synd,outbreak,authors,count=args.count,seed=args.seed,as_of=args.as_of,syndrome_code=args.outbreak_syndrome)
            missing=persist(db,rows,outbreak['id'],synd[args.outbreak_syndrome],args.as_of,dry_run=not args.apply)
            result=summary(rows,synd,outbreak,args.as_of,args.outbreak_syndrome)
            result.update(mode='applied' if args.apply else 'dry-run',new_rows=missing)
        print(json.dumps(result,ensure_ascii=False,indent=2))
    except ValueError as exc:
        raise SystemExit(str(exc)) from None
    except Exception:
        raise SystemExit('Seed indisponible : vérifier migrations, référentiels et permissions ; aucun détail de connexion affiché.') from None
    finally:
        if engine is not None:engine.dispose()

if __name__=='__main__':main()
