from collections.abc import Iterator

from fastapi import Request
from sqlalchemy import Engine, create_engine
from sqlalchemy.orm import Session, sessionmaker

from app.core.config import Settings


def build_engine(settings: Settings) -> Engine:
    # Aucune connexion ni création de table lors de la construction du moteur.
    return create_engine(
        settings.surveillance_database_url.get_secret_value(),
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
