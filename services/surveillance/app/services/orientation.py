"""Moteur explicite, sans règle clinique embarquée ni appel réseau."""
from pathlib import Path
from typing import Literal
from urllib.parse import urlsplit
from pydantic import Field, StrictBool, StrictInt, model_validator
from fastapi import HTTPException, Request
from app.schemas.common import StrictSchema
from app.schemas.business import AgeGroup, VigilanceLevel, NonemptyText

DISCLAIMER = "Cet outil ne pose pas de diagnostic."
HIGH_MESSAGE = "Rendez-vous sans attendre au centre de santé le plus proche ou appelez les secours."
SyndromeCode = Literal['fever_rash', 'fever_cough', 'acute_diarrhea', 'fever_only']

class Question(StrictSchema):
    key: str = Field(pattern=r'^[a-z][a-z0-9_]*$')
    label: NonemptyText
    syndrome_codes: list[SyndromeCode] = Field(min_length=1)

class Level(StrictSchema):
    code: VigilanceLevel
    label: NonemptyText
    message: NonemptyText

class Rule(StrictSchema):
    priority: StrictInt = Field(ge=1)
    description: NonemptyText
    level: VigilanceLevel
    syndrome_codes: list[SyndromeCode] = Field(min_length=1)
    age_groups: list[AgeGroup] = Field(min_length=1)
    answers: dict[str, StrictBool] = Field(min_length=1)

class RuleSet(StrictSchema):
    version: NonemptyText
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
        levels = [level.code for level in self.levels]
        if len(levels) != len(set(levels)):
            raise ValueError('Niveaux uniques requis.')
        for scope in [q.syndrome_codes for q in self.questions] + [r.syndrome_codes for r in self.rules] + [r.age_groups for r in self.rules]:
            if len(scope) != len(set(scope)):
                raise ValueError('Périmètre sans doublon requis.')
        for source in self.source_urls:
            parsed = urlsplit(source)
            if parsed.scheme not in {'http', 'https'} or not parsed.hostname or parsed.username or parsed.password:
                raise ValueError('Référence HTTP(S) sans identifiants requise.')
        if self.status == 'approved':
            if not (self.approval_reference and self.approval_reference.strip() and self.source_urls and self.rules):
                raise ValueError('Validation humaine documentée requise.')
            if {l.code for l in self.levels} != set(VigilanceLevel) or len(self.levels) != 3:
                raise ValueError('Trois niveaux requis.')
            if next(l.message for l in self.levels if l.code == 'high') != HIGH_MESSAGE:
                raise ValueError('Consigne haute obligatoire.')
        for r in self.rules:
            if r.level not in levels:
                raise ValueError('Niveau de règle non défini.')
            for code in r.syndrome_codes:
                allowed = {q.key for q in self.questions if code in q.syndrome_codes}
                if not set(r.answers) <= allowed:
                    raise ValueError('Question inconnue pour ce syndrome.')
        # Refuser une priorité qui masquerait un niveau supérieur pour une
        # même combinaison. Aucun score clinique : simple cohérence logique.
        rank = {'low': 0, 'moderate': 1, 'high': 2}
        ordered = sorted(self.rules, key=lambda rule: rule.priority)
        for index, first in enumerate(ordered):
            for later in ordered[index + 1:]:
                overlaps = (set(first.syndrome_codes) & set(later.syndrome_codes)
                            and set(first.age_groups) & set(later.age_groups)
                            and all(first.answers[key] == later.answers[key]
                                    for key in first.answers.keys() & later.answers.keys()))
                if overlaps and rank[first.level] < rank[later.level]:
                    raise ValueError('Une règle prioritaire masque un niveau supérieur.')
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
        published = []
        for rule in sorted(c.rules, key=lambda r: r.priority):
            conditions = ' ET '.join(f'{key}={str(value).lower()}' for key, value in sorted(rule.answers.items()))
            published.append(dict(priority=rule.priority, level=rule.level,
                description=f'{rule.description} Conditions cumulatives : syndrome parmi [{", ".join(rule.syndrome_codes)}] ; '
                            f'âge parmi [{", ".join(rule.age_groups)}] ; {conditions}. '
                            'La première règle correspondante par priorité croissante s’applique.'))
        return dict(version=c.version, source_urls=c.source_urls,
            questions=[q.model_dump(mode='json') for q in c.questions],
            levels=[l.model_dump(mode='json') for l in c.levels],
            rules=published,
            disclaimer=DISCLAIMER)


def load_engine(path: Path):
    return OrientationEngine(RuleSet.model_validate_json(path.read_text(encoding='utf-8')))


def get_orientation(request: Request) -> OrientationEngine:
    return request.app.state.orientation
