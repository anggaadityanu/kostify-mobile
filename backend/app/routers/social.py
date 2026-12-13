import httpx
from fastapi import APIRouter, Depends, HTTPException
from google.auth.transport import requests as g_requests
from google.oauth2 import id_token
from pydantic import BaseModel
from sqlalchemy import select
from sqlalchemy.orm import Session
from ..config import settings
from ..database import get_db
from ..models import LARAVEL_USER_TYPE, ModelHasRole, Role, Tenant, User, get_role_names
from ..security import create_access_token, new_refresh_token_value, hash_token, now_utc, now_wib
from ..models import RefreshToken
from datetime import timedelta

router = APIRouter(prefix="/auth", tags=["Autentikasi"])


class GoogleLogin(BaseModel):
    access_token: str


@router.post("/google")
def google_login(data: GoogleLogin, db: Session = Depends(get_db)):
    r = httpx.get(
        "https://www.googleapis.com/oauth2/v3/userinfo",
        headers={"Authorization": f"Bearer {data.access_token}"},
        timeout=15,
    )
    if r.status_code != 200:
        raise HTTPException(status_code=401, detail="Token Google tidak valid.")
    info = r.json()

    email = (info.get("email") or "").lower()
    name = info.get("name") or email.split("@")[0]
    if not email or not info.get("email_verified"):
        raise HTTPException(status_code=401, detail="Email Google belum terverifikasi.")

    user = db.scalar(select(User).where(User.email == email))
    if user is None:
        now = now_wib()
        user = User(name=name, email=email, password="!google", is_active=True,
                    created_at=now, updated_at=now)
        db.add(user)
        db.flush()
        tenant_role = db.scalar(select(Role).where(Role.name == "tenant", Role.guard_name == "web"))
        db.add(ModelHasRole(role_id=tenant_role.id, model_type=LARAVEL_USER_TYPE, model_id=user.id))
        db.commit()

    if not user.is_active:
        raise HTTPException(status_code=403, detail="Akun Anda dinonaktifkan.")

    roles = get_role_names(db, user.id)
    role = "owner" if "owner" in roles else "tenant" if "tenant" in roles else None
    if role is None:
        raise HTTPException(status_code=403, detail="Akun ini hanya dapat digunakan di panel web.")

    access, expires_in = create_access_token(user.id, role)
    raw_refresh = new_refresh_token_value()
    db.add(RefreshToken(user_id=user.id, token_hash=hash_token(raw_refresh),
                        expires_at=now_utc() + timedelta(days=settings.refresh_expire_days)))
    db.commit()
    return {
        "access_token": access,
        "refresh_token": raw_refresh,
        "token_type": "bearer",
        "expires_in": expires_in,
        "user": {"id": user.id, "name": user.name, "email": user.email, "role": role},
    }