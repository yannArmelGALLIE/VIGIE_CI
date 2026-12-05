import logging
from collections.abc import Mapping

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from starlette.exceptions import HTTPException
from starlette.middleware.cors import CORSMiddleware
from starlette.responses import JSONResponse, Response

from app.core.logging import LOGGER_NAME
from app.schemas.common import ErrorBody, ErrorDetail, ErrorResponse

logger = logging.getLogger(LOGGER_NAME)
ERRORS = {
    400: ("BUSINESS_RULE_VIOLATION", "Requête invalide."),
    401: ("UNAUTHORIZED", "Authentification requise ou invalide."),
    403: ("FORBIDDEN", "Permissions insuffisantes."),
    404: ("NOT_FOUND", "Ressource introuvable."),
    405: ("METHOD_NOT_ALLOWED", "Méthode non autorisée."),
    409: ("CONFLICT", "Conflit avec l'état actuel de la ressource."),
    422: ("VALIDATION_ERROR", "Données de requête invalides."),
    429: ("RATE_LIMITED", "Trop de requêtes."),
    500: ("INTERNAL_ERROR", "Une erreur interne est survenue."),
    503: ("SERVICE_UNAVAILABLE", "Service temporairement indisponible."),
}


def error_response(status: int, details: list[ErrorDetail] | None = None, headers: Mapping[str, str] | None = None) -> JSONResponse:
    code, message = ERRORS.get(status, ("HTTP_ERROR", "La requête a échoué."))
    safe_headers = {key: value for key, value in (headers or {}).items() if key.lower() in {"www-authenticate", "retry-after", "allow", "vary"} or key.lower().startswith("access-control-")}
    if status == 401:
        safe_headers = {key: value for key, value in safe_headers.items() if key.lower() != "www-authenticate"}
        safe_headers["WWW-Authenticate"] = "Bearer"
    payload = ErrorResponse(error=ErrorBody(code=code, message=message, details=details or []))
    return JSONResponse(status_code=status, content=payload.model_dump(), headers=safe_headers)


class StandardCORSMiddleware(CORSMiddleware):
    def preflight_response(self, request_headers) -> Response:
        response = super().preflight_response(request_headers)
        if response.status_code >= 400:
            return error_response(response.status_code, headers=response.headers)
        return response


def register_error_handlers(app: FastAPI) -> None:
    @app.exception_handler(HTTPException)
    async def http_error(request: Request, exc: HTTPException) -> JSONResponse:
        # Le détail brut d'une exception peut contenir des secrets.
        return error_response(exc.status_code, headers=exc.headers)

    @app.exception_handler(RequestValidationError)
    async def validation_error(request: Request, exc: RequestValidationError) -> JSONResponse:
        details = []
        for error in exc.errors()[:20]:
            # Les noms des champs supplémentaires et les clés d'un dictionnaire
            # sont eux aussi contrôlés par le client : ne pas les recopier.
            location = error.get("loc", ())
            field = str(location[0]) if location and location[0] in {"body", "query", "path", "header", "cookie"} else "request"
            message = {
                "missing": "Champ requis.",
                "extra_forbidden": "Champ supplémentaire interdit.",
            }.get(error["type"], "Valeur invalide.")
            details.append(ErrorDetail(field=field, message=message))
        return error_response(422, details)

    @app.middleware("http")
    async def handle_unexpected_errors(request: Request, call_next):
        try:
            return await call_next(request)
        except Exception:
            # Intercepter avant ServerErrorMiddleware évite que l'exception soit
            # réémise puis journalisée par Uvicorn avec son contenu sensible.
            logger.error("request_failed")
            return error_response(500)
