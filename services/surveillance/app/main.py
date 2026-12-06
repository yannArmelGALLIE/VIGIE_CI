import logging
import asyncio
from contextlib import asynccontextmanager

from fastapi import FastAPI

from app.core.config import Settings
from app.core.database import Database
from app.core.errors import StandardCORSMiddleware, register_error_handlers
from app.core.logging import LOGGER_NAME
from app.routers.health import router as health_router
from app.routers.reports import router as reports_router
from app.routers.orientation import router as orientation_router
from app.services.orientation import load_engine
from app.schemas.common import ErrorResponse
from app.routers.alerts import router as alerts_router
from app.services.detection_runner import DetectionRunner
from app.routers.dashboard import router as dashboard_router
from app.routers.messages import router as messages_router

logger = logging.getLogger(LOGGER_NAME)


def create_app(settings: Settings | None = None) -> FastAPI:
    settings = settings or Settings()
    database = Database(settings)

    @asynccontextmanager
    async def lifespan(app: FastAPI):
        logger.info("service_started")
        app.state.detection.start()
        try:
            yield
        finally:
            await asyncio.to_thread(app.state.detection.stop)
            database.engine.dispose()
            logger.info("service_stopped")

    app = FastAPI(
        title="VIGIE CI — Surveillance Service",
        version="0.1.0",
        docs_url="/docs",
        openapi_url="/openapi.json",
        redoc_url=None,
        lifespan=lifespan,
        responses={status: {"model": ErrorResponse} for status in (401, 403, 404, 409, 422, 500, 503)},
    )
    app.state.orientation = load_engine(settings.orientation_rules_path)
    app.state.settings = settings
    app.state.database = database
    app.state.detection = DetectionRunner(database.session_factory,settings)
    register_error_handlers(app)
    # CORS entoure également les réponses d'erreur générées par le service.
    app.add_middleware(
        StandardCORSMiddleware,
        allow_origins=settings.cors_origins,
        allow_credentials=settings.cors_allow_credentials,
        allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
        # Idempotency-Key est envoyé par les clients sur POST /reports ; sans lui le preflight navigateur échoue (400).
        allow_headers=["Authorization", "Content-Type", "Idempotency-Key"],
        expose_headers=["X-Orientation-Status", "X-Detection-Mode", "X-Detection-As-Of"],
    )
    app.include_router(health_router)
    app.include_router(reports_router, prefix=settings.api_prefix)
    app.include_router(orientation_router, prefix=settings.api_prefix)
    app.include_router(alerts_router, prefix=settings.api_prefix)
    app.include_router(dashboard_router, prefix=settings.api_prefix)
    app.include_router(messages_router, prefix=settings.api_prefix)
    return app
