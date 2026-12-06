from typing import Annotated
from fastapi import APIRouter, Depends, Response
from app.services.orientation import OrientationEngine, get_orientation
from app.schemas.common import StrictSchema
from app.services.orientation import Question, Level
from app.schemas.business import VigilanceLevel

class PublicRule(StrictSchema):
    priority: int
    description: str
    level: VigilanceLevel

class PublicRules(StrictSchema):
    version: str
    source_urls: list[str]
    questions: list[Question]
    levels: list[Level]
    rules: list[PublicRule]
    disclaimer: str

router = APIRouter(prefix='/orientation', tags=['Orientation'])

@router.get('/rules', response_model=PublicRules, description='Public, hors ligne. Version pending-validation : aucune règle clinique active ; POST reports renvoie 503. Le statut est aussi fourni par X-Orientation-Status.')
def rules(response: Response, engine: Annotated[OrientationEngine, Depends(get_orientation)]):
    response.headers['X-Orientation-Status'] = engine.config.status
    return engine.public_rules()
