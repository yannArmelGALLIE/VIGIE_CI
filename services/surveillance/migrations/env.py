from alembic import context
from sqlalchemy import text

from app.core.config import Settings
from app.core.database import build_engine
from app.core.migrations import VERSION_TABLE, include_name, include_object
from app.models import Base
from app.models.base import SURVEILLANCE_SCHEMA


def configuration():
    return dict(
        target_metadata=Base.metadata,
        include_schemas=True,
        include_name=include_name,
        include_object=include_object,
        version_table=VERSION_TABLE,
        version_table_schema=SURVEILLANCE_SCHEMA,
        compare_type=True,
    )


def run_migrations_offline():
    settings = Settings()
    context.configure(
        url=settings.surveillance_database_url.get_secret_value(),
        literal_binds=True,
        dialect_opts={"paramstyle": "named"},
        **configuration(),
    )
    with context.begin_transaction():
        context.run_migrations()


def run_migrations_online():
    engine = build_engine(Settings())
    try:
        with engine.connect() as connection:
            exists = connection.execute(text("SELECT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'surveillance')")).scalar_one()
            connection.rollback()
            if not exists:
                raise RuntimeError("Le schéma surveillance doit être provisionné avant les migrations.")
            context.configure(connection=connection, **configuration())
            with context.begin_transaction():
                context.run_migrations()
    finally:
        engine.dispose()


if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()
