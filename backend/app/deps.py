import jwt
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from .database import get_db
from .models import User, get_role_names
from .security import decode_access_token

bearer = HTTPBearer(auto_error=False)


def get_current_user(
    creds: HTTPAuthorizationCredentials | None = Depends(bearer),
    db: Session = Depends(get_db),
) -> User:
    unauthorized = HTTPException(
        status_code=401,
        detail="Token tidak valid atau sudah kedaluwarsa.",
        headers={"WWW-Authenticate": "Bearer"},
    )
    if creds is None:
        raise unauthorized
    try:
        payload = decode_access_token(creds.credentials)
    except jwt.PyJWTError:
        raise unauthorized

    user = db.get(User, int(payload["sub"]))
    if user is None or not user.is_active:
        raise unauthorized
    return user


def require_role(*allowed: str):
    """Dipakai nanti: Depends(require_role("owner")) untuk endpoint khusus owner."""

    def checker(
        user: User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ) -> User:
        if not set(get_role_names(db, user.id)) & set(allowed):
            raise HTTPException(status_code=403, detail="Anda tidak memiliki akses.")
        return user

    return checker

MOBILE_ROLES = ("tenant", "owner")


def pick_role(roles: list[str]) -> str | None:
    for r in MOBILE_ROLES:
        if r in roles:
            return r
    return None


def get_optional_user(
    creds: HTTPAuthorizationCredentials | None = Depends(bearer),
    db: Session = Depends(get_db),
) -> User | None:
    """Seperti get_current_user, tapi mengembalikan None (bukan error) bila
    token tidak ada/tidak valid. Dipakai GraphQL."""
    if creds is None:
        return None
    try:
        payload = decode_access_token(creds.credentials)
        user = db.get(User, int(payload["sub"]))
    except (jwt.PyJWTError, KeyError, ValueError):
        return None
    if user is None or not user.is_active:
        return None
    return user