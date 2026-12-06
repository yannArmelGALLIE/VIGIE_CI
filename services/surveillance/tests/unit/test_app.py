import pytest
from fastapi.testclient import TestClient
from sqlalchemy.exc import OperationalError, TimeoutError

from app.models import Base

pytestmark = pytest.mark.unit


def test_application_startup_does_not_connect_or_create_tables(app, monkeypatch):
    def unexpected(*args, **kwargs):
        pytest.fail("Le démarrage ne doit ni contacter PostgreSQL ni créer de tables.")

    monkeypatch.setattr(app.state.database.engine, "connect", unexpected)
    monkeypatch.setattr(Base.metadata, "create_all", unexpected)
    with TestClient(app) as client:
        assert client.get("/openapi.json").status_code == 200
    assert len([table for table in Base.metadata.tables.values() if table.schema == "surveillance"]) == 7


def test_health_checks_postgresql(app, mock_db):
    with TestClient(app) as client:
        response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok", "service": "surveillance", "database": "available"}
    mock_db.execute.assert_called_once()
    assert str(mock_db.execute.call_args.args[0]) == "SELECT 1"


@pytest.mark.parametrize("error", [
    OperationalError("SELECT 1", {}, Exception("sensitive-marker")),
    TimeoutError("sensitive-marker"),
])
def test_health_unavailable(app, mock_db, error, caplog):
    mock_db.execute.side_effect = error
    with TestClient(app) as client:
        response = client.get("/health")
    assert response.status_code == 503
    assert response.json()["error"] == {
        "code": "SERVICE_UNAVAILABLE", "message": "Service temporairement indisponible.", "details": [],
    }
    assert "sensitive-marker" not in response.text + caplog.text


def test_health_rejects_unexpected_probe_result(app, mock_db):
    mock_db.execute.return_value.scalar_one.return_value = 0
    with TestClient(app) as client:
        assert client.get("/health").status_code == 503



def test_docs_and_openapi_are_public_and_unprefixed(app):
    with TestClient(app) as client:
        assert client.get("/docs").status_code == 200

        response = client.get("/openapi.json")
        assert response.status_code == 200

        specification = response.json()

        assert set(specification["paths"]) == {
            "/health",
            "/api/v1/reports",
            "/api/v1/reports/{id}",
            "/api/v1/orientation/rules",
            "/api/v1/alerts",
            "/api/v1/alerts/{id}",
            "/api/v1/alerts/{id}/status",
            "/api/v1/alerts/{id}/history",
            "/api/v1/alerts/evaluate",
            "/api/v1/alert-settings",
            "/api/v1/dashboard/summary",
            "/api/v1/dashboard/timeseries",
            "/api/v1/dashboard/localities",
            "/api/v1/dashboard/syndromes",
            "/api/v1/prevention/messages",
            "/api/v1/management/messages",
            "/api/v1/management/messages/{id}",
        }

        assert specification["paths"]["/health"]["get"]["responses"]["503"]["content"]["application/json"]["schema"]["$ref"].endswith("/ErrorResponse")

        assert client.get("/api/v1/health").status_code == 404
        assert client.get("/api/v1/reports").status_code == 401


def test_cors_preflight_allows_configured_origin_and_authorization(app):
    with TestClient(app) as client:
        response = client.options("/health", headers={
            "Origin": "http://localhost:3000", "Access-Control-Request-Method": "GET",
            "Access-Control-Request-Headers": "authorization,content-type",
        })
    assert response.status_code == 200
    assert response.headers["access-control-allow-origin"] == "http://localhost:3000"
    assert "authorization" in response.headers["access-control-allow-headers"].lower()


def test_cors_rejected_preflight_has_standard_error(app):
    with TestClient(app) as client:
        response = client.options("/health", headers={"Origin": "https://untrusted.test", "Access-Control-Request-Method": "GET"})
    assert response.status_code == 400
    assert response.json()["error"]["code"] == "BUSINESS_RULE_VIOLATION"
    assert "access-control-allow-origin" not in response.headers


def test_cors_preflight_allows_idempotency_key_on_reports(app):
    # Régression : le client envoie Idempotency-Key sur POST /reports ; un preflight 400 bloque le navigateur.
    with TestClient(app) as client:
        response = client.options("/api/v1/reports", headers={
            "Origin": "http://localhost:3000", "Access-Control-Request-Method": "POST",
            "Access-Control-Request-Headers": "authorization,content-type,idempotency-key"})
    assert response.status_code == 200
    assert "idempotency-key" in response.headers["access-control-allow-headers"].lower()


def test_detection_lists_districts_without_reading_identity_districts(settings):
    # Régression : vigie_surveillance n'a pas SELECT sur identity.districts.
    from unittest.mock import MagicMock
    from app.services.detection_runner import DetectionRunner
    session = MagicMock()
    session.__enter__.return_value = session
    session.execute.return_value.scalars.return_value.all.return_value = []
    runner = DetectionRunner(lambda: session, settings)
    assert runner.run_once() is True
    sql = str(session.execute.call_args_list[0].args[0])
    assert "identity.districts" not in sql and "identity.localities" in sql
