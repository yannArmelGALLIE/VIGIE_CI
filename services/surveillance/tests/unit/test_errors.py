import pytest
from fastapi import HTTPException
from fastapi.testclient import TestClient
from pydantic import field_validator

from app.schemas.common import StrictSchema

pytestmark = pytest.mark.unit


@pytest.mark.parametrize("status,code", [
    (400, "BUSINESS_RULE_VIOLATION"), (401, "UNAUTHORIZED"), (403, "FORBIDDEN"),
    (404, "NOT_FOUND"), (409, "CONFLICT"), (422, "VALIDATION_ERROR"),
    (429, "RATE_LIMITED"), (500, "INTERNAL_ERROR"), (503, "SERVICE_UNAVAILABLE"),
])
def test_http_errors_match_contract(app, status, code):
    @app.get("/_test/error")
    def fail():
        raise HTTPException(status, detail="sensitive-marker", headers={"Retry-After": "5"})

    with TestClient(app) as client:
        response = client.get("/_test/error")
    assert response.status_code == status
    assert response.json()["error"]["code"] == code
    assert response.json()["error"]["details"] == []
    assert "sensitive-marker" not in response.text
    assert response.headers["retry-after"] == "5"
    if status == 401:
        assert response.headers["www-authenticate"] == "Bearer"


def test_unknown_route_and_wrong_method(app):
    with TestClient(app) as client:
        assert client.get("/unknown").json()["error"]["code"] == "NOT_FOUND"
        response = client.post("/health")
        assert response.status_code == 405
        assert response.json()["error"]["code"] == "METHOD_NOT_ALLOWED"
        assert "GET" in response.headers["allow"]


def test_unhandled_exception_is_sanitized_and_keeps_cors(app, caplog):
    @app.get("/_test/unexpected")
    def fail():
        raise RuntimeError("sensitive-marker")

    with TestClient(app) as client:
        response = client.get("/_test/unexpected", headers={"Origin": "http://localhost:3000"})
    assert response.status_code == 500
    assert response.json()["error"]["code"] == "INTERNAL_ERROR"
    assert response.headers["access-control-allow-origin"] == "http://localhost:3000"
    assert "sensitive-marker" not in response.text + caplog.text


class TestPayload(StrictSchema):
    __test__ = False
    count: int

    @field_validator("count")
    @classmethod
    def positive_count(cls, value):
        if value < 0:
            raise ValueError("sensitive-marker")
        return value


@pytest.mark.parametrize("payload", [{"count": "sensitive-marker"}, {"count": -1}, {"count": 1, "sensitive-marker": "sensitive-marker"}, {}])
def test_validation_error_omits_inputs_context_and_raw_messages(app, payload):
    @app.post("/_test/validate")
    def validate(body: TestPayload):
        return body

    with TestClient(app) as client:
        response = client.post("/_test/validate", json=payload)
    assert response.status_code == 422
    assert response.json()["error"]["code"] == "VALIDATION_ERROR"
    assert response.json()["error"]["details"]
    assert set(response.json()["error"]["details"][0]) == {"field", "message"}
    assert "sensitive-marker" not in response.text
