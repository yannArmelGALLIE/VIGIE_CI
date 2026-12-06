from collections.abc import Iterator
from pathlib import Path

from fastapi import Request
from sqlalchemy import Engine, create_engine
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.engine import make_url

from app.core.config import Settings, SERVICE_ROOT


def build_engine(settings: Settings) -> Engine:
    # Aucune connexion ni création de table lors de la construction du moteur.
    url = make_url(settings.surveillance_database_url.get_secret_value())
    rootcert = url.query.get("sslrootcert")
    # Les certificats relatifs au service ne doivent pas dépendre du cwd Render.
    # La valeur spéciale libpq "system" reste inchangée, sans repli TLS.
    if isinstance(rootcert, str) and rootcert and rootcert != "system" and not Path(rootcert).is_absolute():
        url = url.update_query_dict({"sslrootcert": str((SERVICE_ROOT / rootcert).resolve())})
    return create_engine(
        url,
        pool_pre_ping=True,
        pool_timeout=settings.db_pool_timeout,
        echo=False,
        hide_parameters=True,
        connect_args={
            "connect_timeout": settings.db_connect_timeout,
            "options": (
                "-c timezone=UTC "
                f"-c statement_timeout={settings.db_statement_timeout_ms}"
            ),
        },
    )


class Database:
    def __init__(self, settings: Settings) -> None:
        self.engine = build_engine(settings)
        self.session_factory = sessionmaker(
            bind=self.engine, autoflush=False, expire_on_commit=False
        )


def get_db(request: Request) -> Iterator[Session]:
    # La fermeture annule une transaction non validée et rend la connexion au pool.
    # Les futures opérations métier devront valider explicitement leur transaction.
    with request.app.state.database.session_factory() as session:
        yield session
