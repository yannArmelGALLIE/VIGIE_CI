import logging
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.logging import LOGGER_NAME
from app.schemas.common import ErrorResponse, HealthResponse

router = APIRouter(tags=["Infrastructure"])
logger = logging.getLogger(LOGGER_NAME)


@router.get("/health", response_model=HealthResponse, responses={503: {"model": ErrorResponse}})
def health(db: Annotated[Session, Depends(get_db)]) -> HealthResponse:
    """Vérifie PostgreSQL avec une requête réelle, sans créer de schéma."""
    try:
        available = db.execute(text("SELECT 1")).scalar_one() == 1
    except SQLAlchemyError:
        available = False
    if not available:
        logger.warning("database_unavailable")
        raise HTTPException(status_code=503)
    return HealthResponse()
