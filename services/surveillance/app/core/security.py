"""Authentification en lecture seule ; aucune émission de JWT."""
from typing import Annotated, Literal
from uuid import UUID

import jwt
from cryptography.hazmat.primitives.serialization import load_pem_public_key
from cryptography.hazmat.primitives.asymmetric.rsa import RSAPublicKey
from fastapi import Depends, HTTPException, Request
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from pydantic import BaseModel, ConfigDict, StrictInt, StrictStr, ValidationError, model_validator
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.core.config import Settings

Role = Literal['asc', 'supervisor', 'admin']
bearer = HTTPBearer(auto_error=False)


def unauthorized():
    return HTTPException(401, headers={'WWW-Authenticate': 'Bearer'})


class UserContext(BaseModel):
    model_config = ConfigDict(frozen=True, extra='forbid')
    id: UUID
    username: StrictStr
    role: Role
    district_id: UUID | None
    locality_id: UUID | None

    @model_validator(mode='after')
    def consistent_scope(self):
        valid = {
            'asc': self.district_id is not None and self.locality_id is not None,
            'supervisor': self.district_id is not None and self.locality_id is None,
            'admin': self.district_id is None and self.locality_id is None,
        }
        if not self.username.strip() or not valid[self.role]:
            raise ValueError('Contexte utilisateur invalide.')
        return self


class TokenClaims(BaseModel):
    model_config = ConfigDict(extra='ignore')
    sub: StrictStr
    username: StrictStr
    role: Role
    district_id: StrictStr | None
    locality_id: StrictStr | None
    iss: Literal['vigie-ci-auth']
    aud: Literal['vigie-ci-api']
    iat: StrictInt
    exp: StrictInt


def decode_user(token: str, settings: Settings) -> UserContext:
    try:
        public_key = load_pem_public_key(settings.jwt_public_key_path.read_bytes())
        if not isinstance(public_key, RSAPublicKey) or public_key.key_size < 2048:
            raise ValueError('Invalid key')
    except (OSError, ValueError, TypeError):
        raise HTTPException(503) from None
    try:
        # PyJWT require considère null comme absent ; les rattachements nuls sont
        # pourtant obligatoires pour certains rôles. Leur présence est vérifiée après.
        payload = jwt.decode(token, public_key, algorithms=['RS256'],
            issuer=settings.jwt_issuer, audience=settings.jwt_audience,
            leeway=settings.jwt_leeway_seconds,
            options={'require': ['sub','username','role','iss','aud','iat','exp'], 'strict_aud': True})
        claims = TokenClaims.model_validate(payload)
        if claims.iat < 0 or claims.exp <= claims.iat:
            raise ValueError('Invalid timestamps')
        return UserContext(id=UUID(claims.sub), username=claims.username,
            role=claims.role,
            district_id=UUID(claims.district_id) if claims.district_id is not None else None,
            locality_id=UUID(claims.locality_id) if claims.locality_id is not None else None)
    except (jwt.InvalidTokenError, ValidationError, ValueError, TypeError):
        raise unauthorized() from None


def verify_current_user(user: UserContext, db: Session) -> UserContext:
    try:
        row = db.execute(text('SELECT id, role, district_id, locality_id, is_active '
                              'FROM identity.user_access WHERE id = :id'), {'id': user.id}).mappings().one_or_none()
        if row is None or row['is_active'] is not True:
            raise unauthorized()
        if (row['role'], row['district_id'], row['locality_id']) != (user.role, user.district_id, user.locality_id):
            raise unauthorized()
        if user.role == 'asc':
            district = db.execute(text('SELECT district_id FROM identity.localities WHERE id = :id'),
                                  {'id': user.locality_id}).scalar_one_or_none()
            if district != user.district_id:
                raise unauthorized()
    except SQLAlchemyError:
        raise HTTPException(503) from None
    return user


def optional_user(request: Request,
                  credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)],
                  db: Annotated[Session, Depends(get_db)]) -> UserContext | None:
    headers = request.headers.getlist('authorization')
    if not headers:
        return None
    # Une valeur vide, un mauvais schéma ou plusieurs en-têtes ne sont pas anonymes.
    if len(headers) != 1 or credentials is None:
        raise unauthorized()
    parts = headers[0].split()
    if len(parts) != 2 or parts[0].lower() != 'bearer':
        raise unauthorized()
    return verify_current_user(decode_user(parts[1], request.app.state.settings), db)


def required_user(user: Annotated[UserContext | None, Depends(optional_user)]) -> UserContext:
    if user is None:
        raise unauthorized()
    return user


def require_roles(*roles: Role):
    if not roles or any(role not in {'asc','supervisor','admin'} for role in roles):
        raise ValueError('Rôles requis invalides.')
    def dependency(user: Annotated[UserContext, Depends(required_user)]) -> UserContext:
        if user.role not in roles:
            raise HTTPException(403)
        return user
    return dependency


require_asc = require_roles('asc')
require_supervisor = require_roles('supervisor')


def optional_reporter(user: Annotated[UserContext | None, Depends(optional_user)]) -> UserContext | None:
    """Future création publique de signalement : citoyen ou ASC seulement."""
    if user is not None and user.role != 'asc':
        raise HTTPException(403)
    return user
