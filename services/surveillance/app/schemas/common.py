from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


class StrictSchema(BaseModel):
    model_config = ConfigDict(extra="forbid")


class ErrorDetail(StrictSchema):
    field: str
    message: str


class ErrorBody(StrictSchema):
    code: str
    message: str
    details: list[ErrorDetail] = Field(default_factory=list)


class ErrorResponse(StrictSchema):
    error: ErrorBody


class HealthResponse(StrictSchema):
    status: Literal["ok"] = "ok"
    service: Literal["surveillance"] = "surveillance"
    database: Literal["available"] = "available"
