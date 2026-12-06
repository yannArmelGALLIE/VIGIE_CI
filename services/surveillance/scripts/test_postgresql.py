"""Lance tous les tests dans un cluster PostgreSQL temporaire avec SCRAM.

Ne lit jamais .env. Ne contacte jamais la base principale.
Usage Windows : python -m scripts.test_postgresql --pg-bin "C:/Program Files/PostgreSQL/18/bin"
"""
import argparse
import os
from pathlib import Path
import secrets
import shutil
import socket
import subprocess
import sys
import tempfile

import psycopg
from psycopg import sql

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--pg-bin', type=Path, default=Path('C:/Program Files/PostgreSQL/18/bin'))
    parser.add_argument('--junitxml', type=Path)
    args = parser.parse_args()
    extension = '.exe' if os.name == 'nt' else ''
    initdb = args.pg_bin / ('initdb' + extension)
    pg_ctl = args.pg_bin / ('pg_ctl' + extension)
    if not initdb.is_file() or not pg_ctl.is_file():
        raise SystemExit('Binaires PostgreSQL introuvables : renseigner --pg-bin.')
    temp_root = Path(tempfile.mkdtemp(prefix='vigie-ci-isolated-')).resolve()
    assert temp_root.parent == Path(tempfile.gettempdir()).resolve()
    data = temp_root / 'data'
    password_file = temp_root / 'password'
    admin_password = secrets.token_hex(24)
    app_password = secrets.token_hex(24)
    password_file.write_text(admin_password, encoding='ascii')
    flags = subprocess.CREATE_NO_WINDOW if os.name == 'nt' else 0
    started = False
    exit_code = 1
    with socket.socket() as listener:
        listener.bind(('127.0.0.1', 0))
        port = listener.getsockname()[1]
    try:
        # Fichier régulier : évite l'héritage bloquant des pipes de pg_ctl sous Windows.
        with (temp_root / 'bootstrap.log').open('w',encoding='utf-8') as log:
            subprocess.run([str(initdb),'-D',str(data),'-U','fixture_owner','--auth=scram-sha-256','--pwfile',str(password_file),'--encoding=UTF8','--locale=C'],stdout=log,stderr=log,check=True,timeout=120,creationflags=flags)
            password_file.unlink()
            subprocess.run([str(pg_ctl),'-D',str(data),'-l',str(temp_root/'server.log'),'-o',f'-h 127.0.0.1 -p {port}','-w','-t','30','start'],stdout=log,stderr=log,check=True,timeout=45,creationflags=flags)
            started=True
        connect = dict(host='127.0.0.1',port=port,user='fixture_owner',password=admin_password,autocommit=True,connect_timeout=5)
        with psycopg.connect(**connect,dbname='postgres') as c:
            c.execute(sql.SQL('CREATE ROLE surveillance_test LOGIN PASSWORD {} NOSUPERUSER NOCREATEDB NOCREATEROLE').format(sql.Literal(app_password)))
            c.execute('CREATE DATABASE vigie_ci_m02_test')
            c.execute('CREATE DATABASE vigie_ci_missing_auth_test')
        with psycopg.connect(**connect,dbname='vigie_ci_missing_auth_test') as c:
            c.execute('CREATE SCHEMA surveillance AUTHORIZATION surveillance_test')
        with psycopg.connect(**connect,dbname='vigie_ci_m02_test') as c:
            c.execute('CREATE SCHEMA surveillance AUTHORIZATION surveillance_test')
            c.execute((ROOT/'tests/identity_fixture.sql').read_text(encoding='utf-8'))
            c.execute('GRANT USAGE ON SCHEMA identity TO surveillance_test')
            c.execute('GRANT REFERENCES (id) ON identity.users, identity.districts, identity.localities, identity.syndromes TO surveillance_test')
            c.execute('GRANT SELECT ON identity.districts, identity.localities, identity.syndromes, identity.user_access TO surveillance_test')
        env=os.environ.copy()
        env['TEST_SURVEILLANCE_DATABASE_URL']=f'postgresql+psycopg://surveillance_test:{app_password}@127.0.0.1:{port}/vigie_ci_m02_test'
        env['TEST_MISSING_AUTH_DATABASE_URL']=f'postgresql+psycopg://surveillance_test:{app_password}@127.0.0.1:{port}/vigie_ci_missing_auth_test'
        env['PYTHONIOENCODING']='utf-8'
        command=[sys.executable,'-m','pytest','-q','-o','junit_logging=system-out','-o','junit_log_passing_tests=true']
        if args.junitxml:
            command+=['--junitxml',str(args.junitxml.resolve())]
        print('Tests sur PostgreSQL isolé, avec rôle applicatif non superutilisateur.',flush=True)
        exit_code=subprocess.run(command,cwd=ROOT,env=env,timeout=240).returncode
    except Exception as exc:
        # Ne jamais afficher les exceptions DB qui pourraient contenir des paramètres.
        diagnostic = str(exc).replace(admin_password, '[masqué]').replace(app_password, '[masqué]')
        print('Échec du lanceur isolé : '+type(exc).__name__+' : '+diagnostic,file=sys.stderr)
        exit_code=1
    finally:
        if started:
            with (temp_root/'shutdown.log').open('w') as log:
                result=subprocess.run([str(pg_ctl),'-D',str(data),'-m','fast','-w','-t','30','stop'],stdout=log,stderr=log,timeout=45,creationflags=flags)
                if result.returncode:
                    print('Arrêt du cluster temporaire à vérifier.',file=sys.stderr)
                    exit_code=1
        if not started or result.returncode==0:
            assert temp_root.parent == Path(tempfile.gettempdir()).resolve()
            shutil.rmtree(temp_root)
    raise SystemExit(exit_code)


if __name__=='__main__':main()
