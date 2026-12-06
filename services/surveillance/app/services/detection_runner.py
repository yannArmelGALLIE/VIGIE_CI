"""Un thread local ; rattrapage périodique complet et verrous PostgreSQL interprocessus."""
from datetime import UTC, datetime
import logging
from threading import Event, Thread
from sqlalchemy import text
from app.core.logging import LOGGER_NAME
from app.services.detection import evaluate_district

logger=logging.getLogger(LOGGER_NAME)


def reference_date(settings):
    return settings.detection_demo_as_of or datetime.now(UTC).date()


class DetectionRunner:
    def __init__(self, session_factory, settings):
        self.session_factory=session_factory
        self.settings=settings
        self.stop_event=Event()
        self.wake_event=Event()
        self.thread=None

    def start(self):
        if self.settings.detection_auto_enabled and self.thread is None:
            self.stop_event.clear()
            self.thread=Thread(target=self._loop,name='surveillance-detection',daemon=False)
            self.thread.start()

    def request_evaluation(self):
        if self.settings.detection_auto_enabled:self.wake_event.set()

    def stop(self):
        self.stop_event.set();self.wake_event.set()
        if self.thread is not None:
            self.thread.join()
            self.thread=None

    def run_once(self):
        try:
            with self.session_factory() as db:
                # vigie_surveillance n'a pas SELECT sur identity.districts (droits minimaux) ;
                # un signalement référence toujours une localité, donc ses districts suffisent.
                districts=db.execute(text('SELECT DISTINCT district_id FROM identity.localities ORDER BY district_id')).scalars().all()
        except Exception:
            logger.warning('detection_dependencies_unavailable')
            return False
        success=True
        for district_id in districts:
            if self.stop_event.is_set():break
            try:
                with self.session_factory() as db, db.begin():
                    evaluate_district(db,district_id,reference_date(self.settings))
            except Exception:
                success=False
                logger.warning('detection_retry_required')
        return success

    def _loop(self):
        # Au démarrage, puis au plus tard au prochain intervalle (dont changement UTC).
        # Un signalement committé réveille immédiatement le thread.
        while not self.stop_event.is_set():
            self.wake_event.clear()
            self.run_once()
            self.wake_event.wait(self.settings.detection_poll_seconds)
