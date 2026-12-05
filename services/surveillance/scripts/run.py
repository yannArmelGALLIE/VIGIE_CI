import logging
from logging.config import dictConfig

import uvicorn
from pydantic import ValidationError
from pydantic_settings.exceptions import SettingsError

from app.core.config import Settings
from app.core.logging import LOGGER_NAME, logging_config
from app.main import create_app


def main() -> None:
    config = logging_config()
    dictConfig(config)
    try:
        settings = Settings()
    except (ValidationError, SettingsError):
        logging.getLogger(LOGGER_NAME).error("configuration_invalid")
        raise SystemExit("Configuration invalide. Vérifiez .env et la clé publique RSA (README).") from None
    uvicorn.run(
        create_app(settings),
        host=settings.surveillance_host,
        port=settings.surveillance_port,
        log_config=config,
        access_log=False,
    )


if __name__ == "__main__":
    main()
