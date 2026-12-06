import json
import logging
from datetime import UTC, datetime

LOGGER_NAME = "vigie_surveillance"
SAFE_EVENTS = frozenset({"service_started", "service_stopped", "database_unavailable", "request_failed", "configuration_invalid"})


class SafeFormatter(logging.Formatter):
    """Journal UTC limité aux événements connus, sans arguments ni exceptions."""

    def format(self, record: logging.LogRecord) -> str:
        event = "runtime_event"
        if record.name == LOGGER_NAME and isinstance(record.msg, str) and record.msg in SAFE_EVENTS and not record.args:
            event = record.msg
        return json.dumps({
            "timestamp": datetime.fromtimestamp(record.created, UTC).isoformat().replace("+00:00", "Z"),
            "level": record.levelname,
            "event": event,
        })


def logging_config() -> dict:
    return {
        "version": 1,
        "disable_existing_loggers": False,
        "formatters": {"safe": {"()": SafeFormatter}},
        "handlers": {"console": {"class": "logging.StreamHandler", "formatter": "safe"}},
        "root": {"handlers": ["console"], "level": "INFO"},
        "loggers": {
            "uvicorn": {"handlers": [], "propagate": True},
            "uvicorn.error": {"handlers": [], "propagate": True},
            "uvicorn.access": {"handlers": [], "propagate": False},
            "sqlalchemy.engine": {"handlers": [], "level": "WARNING", "propagate": True},
        },
    }
