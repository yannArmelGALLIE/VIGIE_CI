"""Contrats JSON ; aucune règle médicale ni calcul de détection."""
from datetime import UTC, date, datetime
from decimal import Decimal
from enum import StrEnum
from typing import Annotated, Generic, Literal, TypeVar
from uuid import UUID

from pydantic import (AfterValidator, AwareDatetime, ConfigDict, Field,
                      StrictBool, StrictInt, field_serializer, field_validator,
                      model_validator)
from app.schemas.common import StrictSchema


class AgeGroup(StrEnum):
    UNDER_FIVE = "0-4"
    CHILD = "5-14"
    YOUTH = "15-24"
    ADULT = "25-44"
    MIDDLE = "45-64"
    SENIOR = "65+"


class Sex(StrEnum):
    MALE = "male"
    FEMALE = "female"
    UNSPECIFIED = "unspecified"


class VigilanceLevel(StrEnum):
    LOW = "low"
    MODERATE = "moderate"
    HIGH = "high"


class ReportSource(StrEnum):
    CITIZEN = "citizen"
    ASC = "asc"


class AlertStatus(StrEnum):
    PENDING = "pending"
    VALIDATED = "validated"
    REJECTED = "rejected"
    CLOSED = "closed"


class MessageStatus(StrEnum):
    DRAFT = "draft"
    PUBLISHED = "published"
    ARCHIVED = "archived"


UTCTimestamp = Annotated[AwareDatetime, AfterValidator(lambda value: value.astimezone(UTC))]
PositiveCount = Annotated[StrictInt, Field(ge=1)]
NonnegativeCount = Annotated[StrictInt, Field(ge=0)]
Multiplier = Annotated[Decimal, Field(gt=0, max_digits=8, decimal_places=3, allow_inf_nan=False)]
Statistic = Annotated[Decimal, Field(ge=0, max_digits=14, decimal_places=4, allow_inf_nan=False)]
NonemptyText = Annotated[str, Field(min_length=1), AfterValidator(lambda value: _nonblank(value))]


def _nonblank(value: str) -> str:
    if not value.strip():
        raise ValueError("Le texte ne doit pas être vide.")
    return value


class ResponseSchema(StrictSchema):
    model_config = ConfigDict(extra="forbid", from_attributes=True)


class ReportCreate(StrictSchema):
    syndrome_id: UUID
    locality_id: UUID
    onset_date: date
    age_group: AgeGroup
    sex: Sex
    household_count: Annotated[PositiveCount, Field(le=2147483647)]
    severity_answers: dict[str, StrictBool]

    @field_validator("onset_date")
    @classmethod
    def not_future(cls, value):
        if value > datetime.now(UTC).date():
            raise ValueError("La date ne peut pas être future.")
        return value


class ReportResponse(ResponseSchema):
    id: UUID
    syndrome_id: UUID
    locality_id: UUID
    onset_date: date
    age_group: AgeGroup
    sex: Sex
    household_count: PositiveCount
    severity_answers: dict[str, StrictBool]
    vigilance_level: VigilanceLevel
    source: ReportSource
    created_at: UTCTimestamp


class OrientationResponse(StrictSchema):
    message: str
    disclaimer: str


class ReportCreatedResponse(StrictSchema):
    id: UUID
    source: ReportSource
    vigilance_level: VigilanceLevel
    orientation: OrientationResponse
    created_at: UTCTimestamp


class EntityReference(StrictSchema):
    id: UUID
    name: str


class AlertMetrics(StrictSchema):
    recent_count: NonnegativeCount
    reference_count: NonnegativeCount
    reference_average: Statistic
    multiplier: Multiplier
    minimum_reports: PositiveCount
    threshold: Annotated[Decimal, Field(ge=0, allow_inf_nan=False)]
    window_days: PositiveCount
    reference_periods: PositiveCount
    recent_start_date: date
    recent_end_date: date
    reference_start_date: date
    reference_end_date: date
    increase_ratio: Annotated[Decimal, Field(ge=0, allow_inf_nan=False)] | None

    @field_serializer("reference_average", "multiplier", "threshold", "increase_ratio", when_used="json")
    def numeric_json(self, value):
        return float(value) if value is not None else None

    @classmethod
    def from_alert(cls, alert):
        # Reconstitution exacte à partir des paramètres HISTORIQUES immuables.
        # NUMERIC(14,4) ne conserve pas toujours la cinquième décimale du produit.
        return cls(
            recent_count=alert.recent_count, reference_count=alert.reference_count,
            reference_average=alert.reference_average, multiplier=alert.multiplier_used,
            minimum_reports=alert.minimum_used, threshold=max(Decimal(alert.minimum_used), Decimal(alert.multiplier_used) * Decimal(alert.reference_average)),
            window_days=alert.window_days_used, reference_periods=alert.reference_periods_used,
            recent_start_date=alert.recent_start_date, recent_end_date=alert.recent_end_date,
            reference_start_date=alert.reference_start_date, reference_end_date=alert.reference_end_date,
            increase_ratio=None if alert.reference_average == 0 else Decimal(alert.recent_count) / alert.reference_average,
        )


class AlertResponse(StrictSchema):
    id: UUID
    locality: EntityReference
    syndrome: EntityReference
    status: AlertStatus
    metrics: AlertMetrics
    detected_at: UTCTimestamp


class AlertStatusUpdate(StrictSchema):
    status: Literal["validated", "rejected", "closed"]
    comment: NonemptyText


class AlertHistoryResponse(ResponseSchema):
    id: UUID
    alert_id: UUID
    previous_status: AlertStatus | None
    new_status: AlertStatus
    comment: str
    changed_by: UUID | None
    created_at: UTCTimestamp


class AlertSettingsUpdate(StrictSchema):
    window_days: Annotated[StrictInt, Field(ge=1, le=9)]
    multiplier: Multiplier
    minimum_reports: Annotated[PositiveCount, Field(le=2147483647)]

    @field_serializer("multiplier", when_used="json")
    def numeric_json(self, value):
        return float(value)


class AlertSettingsResponse(AlertSettingsUpdate):
    model_config = ConfigDict(extra="forbid", from_attributes=True)
    district_id: UUID
    reference_periods: Literal[4]
    updated_at: UTCTimestamp


class MessageCreate(StrictSchema):
    title: Annotated[NonemptyText, Field(max_length=200)]
    content: NonemptyText
    syndrome_id: UUID
    locality_ids: Annotated[list[UUID], Field(min_length=1)]
    alert_id: UUID | None = None
    source_url: str | None = None
    status: Literal["draft", "published"] = "draft"

    @field_validator("locality_ids")
    @classmethod
    def unique_localities(cls, value):
        if len(value) != len(set(value)):
            raise ValueError("Une localité ne peut être indiquée deux fois.")
        return value


class MessageUpdate(StrictSchema):
    title: Annotated[NonemptyText, Field(max_length=200)] | None = None
    content: NonemptyText | None = None
    syndrome_id: UUID | None = None
    locality_ids: Annotated[list[UUID], Field(min_length=1)] | None = None
    alert_id: UUID | None = None
    source_url: str | None = None
    status: MessageStatus | None = None

    @model_validator(mode="after")
    def validate_patch(self):
        for name in self.model_fields_set - {"alert_id", "source_url"}:
            if getattr(self, name) is None:
                raise ValueError("Ce champ ne peut pas être nul.")
        if self.locality_ids is not None:
            MessageCreate.unique_localities(self.locality_ids)
        return self


class PublicMessageResponse(StrictSchema):
    id: UUID
    title: str
    content: str
    syndrome_id: UUID
    alert_id: UUID | None
    source_url: str | None
    published_at: UTCTimestamp
    is_priority: bool


class ManagementMessageResponse(ResponseSchema):
    id: UUID
    title: str
    content: str
    syndrome_id: UUID
    alert_id: UUID | None
    source_url: str | None
    locality_ids: list[UUID]
    status: MessageStatus
    created_at: UTCTimestamp
    updated_at: UTCTimestamp
    created_by: UUID
    published_by: UUID | None
    published_at: UTCTimestamp | None
    is_priority: bool


class PaginationParams(StrictSchema):
    page: Annotated[int, Field(ge=1)] = 1
    page_size: Annotated[int, Field(ge=1, le=100)] = 20


T = TypeVar("T")


class Page(StrictSchema, Generic[T]):
    items: list[T]
    total: NonnegativeCount
    page: PositiveCount
    page_size: Annotated[StrictInt, Field(ge=1, le=100)]
    total_pages: NonnegativeCount

    @model_validator(mode="after")
    def consistent_totals(self):
        if self.total_pages != (self.total + self.page_size - 1) // self.page_size:
            raise ValueError("Nombre total de pages incohérent.")
        if len(self.items) > self.page_size or len(self.items) > self.total:
            raise ValueError("Pagination incohérente.")
        return self
