"""Moteur explicite, sans règle clinique embarquée ni appel réseau."""
from pathlib import Path
from typing import Literal
from pydantic import Field, StrictBool, model_validator
from fastapi import HTTPException, Request
from app.schemas.common import StrictSchema
from app.schemas.business import AgeGroup, VigilanceLevel

DISCLAIMER = "Cet outil ne pose pas de diagnostic."
HIGH_MESSAGE = "Rendez-vous sans attendre au centre de santé le plus proche ou appelez les secours."

class Question(StrictSchema):
    key: str = Field(min_length=1)
    label: str = Field(min_length=1)
    syndrome_codes: list[str] = Field(min_length=1)

class Level(StrictSchema):
    code: VigilanceLevel
    label: str = Field(min_length=1)
    message: str = Field(min_length=1)

class Rule(StrictSchema):
    priority: int = Field(ge=1)
    description: str = Field(min_length=1)
    level: VigilanceLevel
    syndrome_codes: list[str] = Field(min_length=1)
    age_groups: list[AgeGroup] = Field(min_length=1)
    answers: dict[str, StrictBool] = Field(min_length=1)

class RuleSet(StrictSchema):
    version: str = Field(min_length=1)
    status: Literal['pending_validation', 'approved']
    approval_reference: str | None = None
    source_urls: list[str]
    questions: list[Question]
    levels: list[Level]
    rules: list[Rule]

    @model_validator(mode='after')
    def coherent(self):
        keys = [q.key for q in self.questions]
        priorities = [r.priority for r in self.rules]
        if len(keys) != len(set(keys)) or len(priorities) != len(set(priorities)):
            raise ValueError('Clés et priorités uniques requises.')
        if self.status == 'approved':
            if not (self.approval_reference and self.approval_reference.strip() and self.source_urls and self.rules):
                raise ValueError('Validation humaine documentée requise.')
            if {l.code for l in self.levels} != set(VigilanceLevel) or len(self.levels) != 3:
                raise ValueError('Trois niveaux requis.')
            if next(l.message for l in self.levels if l.code == 'high') != HIGH_MESSAGE:
                raise ValueError('Consigne haute obligatoire.')
        for r in self.rules:
            for code in r.syndrome_codes:
                allowed = {q.key for q in self.questions if code in q.syndrome_codes}
                if not set(r.answers) <= allowed:
                    raise ValueError('Question inconnue pour ce syndrome.')
        return self

class OrientationEngine:
    def __init__(self, config: RuleSet):
        self.config = config

    def evaluate(self, syndrome: str, answers: dict[str, bool], age_group: str):
        if self.config.status != 'approved':
            raise HTTPException(503)
        required = {q.key for q in self.config.questions if syndrome in q.syndrome_codes}
        if not required:
            raise HTTPException(503)
        if set(answers) != required or any(type(v) is not bool for v in answers.values()):
            raise HTTPException(422)
        for rule in sorted(self.config.rules, key=lambda r: r.priority):
            if syndrome in rule.syndrome_codes and age_group in rule.age_groups and all(answers[k] == v for k,v in rule.answers.items()):
                message = next(l.message for l in self.config.levels if l.code == rule.level)
                return rule.level, message
        # Aucun défaut « low » : une combinaison non couverte reste indisponible.
        raise HTTPException(503)

    def public_rules(self):
        c = self.config
        return dict(version=c.version, source_urls=c.source_urls,
            questions=[q.model_dump(mode='json') for q in c.questions],
            levels=[l.model_dump(mode='json') for l in c.levels],
            rules=[r.model_dump(mode='json', include={'priority','description','level'}) for r in c.rules],
            disclaimer=DISCLAIMER)


def load_engine(path: Path):
    return OrientationEngine(RuleSet.model_validate_json(path.read_text(encoding='utf-8')))


def get_orientation(request: Request) -> OrientationEngine:
    return request.app.state.orientation
