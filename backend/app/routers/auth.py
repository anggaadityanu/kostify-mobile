import re
from datetime import timedelta

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..config import settings
from ..database import get_db
from pydantic import BaseModel
from ..deps import get_current_user
from ..errors import validation_error
from ..models import (
    LARAVEL_USER_TYPE,
    ModelHasRole,
    RefreshToken,
    Role,
    User,
    get_role_names,
)
from ..schemas import (
    LoginRequest,
    LogoutRequest,
    RefreshRequest,
    RegisterRequest,
    TokenOut,
    UserOut,
)
from ..security import (
    create_access_token,
    hash_password,
    hash_token,
    new_refresh_token_value,
    now_utc,
    now_wib,
    verify_password,
)

router = APIRouter(prefix="/auth", tags=["Autentikasi"])
class ChangePasswordRequest(BaseModel):
    current_password: str = ""
    new_password: str = ""
    new_password_confirmation: str = ""

# Aplikasi mobile hanya untuk penyewa dan pemilik usaha.
MOBILE_ROLES = ("tenant", "owner")
EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


def _pick_role(roles: list[str]) -> str | None:
    for r in MOBILE_ROLES:
        if r in roles:
            return r
    return None


def _issue_tokens(db: Session, user: User, role: str) -> TokenOut:
    """Membuat access token (JWT) + refresh token baru, lalu menyimpan hash refresh token."""
    access, expires_in = create_access_token(user.id, role)

    raw_refresh = new_refresh_token_value()
    db.add(
        RefreshToken(
            user_id=user.id,
            token_hash=hash_token(raw_refresh),
            expires_at=now_utc() + timedelta(days=settings.refresh_expire_days),
        )
    )
    db.commit()

    return TokenOut(
        access_token=access,
        refresh_token=raw_refresh,
        expires_in=expires_in,
        user=UserOut(id=user.id, name=user.name, email=user.email, role=role),
    )


def _validate_register(data: RegisterRequest, db: Session) -> dict[str, list[str]]:
    """Aturan sama dengan Register.php di web Kostify."""
    errors: dict[str, list[str]] = {}
    name = data.name.strip()
    email = data.email.strip().lower()
    pw = data.password

    if not name:
        errors["name"] = ["Nama wajib diisi."]
    elif len(name) > 255:
        errors["name"] = ["Nama maksimal 255 karakter."]

    if not email:
        errors["email"] = ["Email wajib diisi."]
    elif len(email) > 255 or not EMAIL_RE.match(email):
        errors["email"] = ["Format email tidak valid."]
    elif db.scalar(select(User.id).where(User.email == email)) is not None:
        errors["email"] = ["Email sudah terdaftar."]

    pw_errors: list[str] = []
    if not pw:
        pw_errors.append("Password wajib diisi.")
    else:
        if len(pw) < 8:
            pw_errors.append("Password minimal 8 karakter.")
        if not (re.search(r"[a-z]", pw) and re.search(r"[A-Z]", pw)):
            pw_errors.append("Password harus mengandung huruf besar dan huruf kecil.")
        if not re.search(r"\d", pw):
            pw_errors.append("Password harus mengandung minimal satu angka.")
        if pw != data.password_confirmation:
            pw_errors.append("Konfirmasi password tidak cocok.")
    if pw_errors:
        errors["password"] = pw_errors

    return errors


@router.post("/register", response_model=TokenOut, status_code=201)
def register(data: RegisterRequest, db: Session = Depends(get_db)):
    errors = _validate_register(data, db)
    if errors:
        raise HTTPException(
            status_code=422,
            detail={"message": "Validasi gagal.", "errors": errors},
        )

    tenant_role = db.scalar(
        select(Role).where(Role.name == "tenant", Role.guard_name == "web")
    )
    if tenant_role is None:
        raise HTTPException(
            status_code=500,
            detail="Peran tenant belum tersedia. Jalankan seeder Kostify.",
        )

    now = now_wib()
    user = User(
        name=data.name.strip(),
        email=data.email.strip().lower(),
        password=hash_password(data.password),
        is_active=True,
        created_at=now,
        updated_at=now,
    )
    db.add(user)
    db.flush()  # supaya user.id sudah terisi

    db.add(
        ModelHasRole(
            role_id=tenant_role.id,
            model_type=LARAVEL_USER_TYPE,
            model_id=user.id,
        )
    )
    db.commit()
    return _issue_tokens(db, user, "tenant")


@router.post("/login", response_model=TokenOut)
def login(data: LoginRequest, db: Session = Depends(get_db)):
    user = db.scalar(select(User).where(User.email == data.email.strip().lower()))

    # Pesan sama untuk "email tidak ada" dan "password salah" (tidak membocorkan akun)
    if user is None or not verify_password(data.password, user.password):
        raise HTTPException(status_code=401, detail="Email atau password salah.")
    if not user.is_active:
        raise HTTPException(status_code=403, detail="Akun Anda dinonaktifkan.")

    role = _pick_role(get_role_names(db, user.id))
    if role is None:
        raise HTTPException(
            status_code=403,
            detail="Akun ini hanya dapat digunakan di panel web.",
        )
    return _issue_tokens(db, user, role)


@router.post("/refresh", response_model=TokenOut)
def refresh(data: RefreshRequest, db: Session = Depends(get_db)):
    invalid = HTTPException(
        status_code=401,
        detail="Refresh token tidak valid atau sudah kedaluwarsa.",
    )
    stored = db.scalar(
        select(RefreshToken).where(RefreshToken.token_hash == hash_token(data.refresh_token))
    )
    if stored is None or stored.revoked_at is not None or stored.expires_at < now_utc():
        raise invalid

    user = db.get(User, stored.user_id)
    if user is None or not user.is_active:
        raise invalid
    role = _pick_role(get_role_names(db, user.id))
    if role is None:
        raise invalid

    # Rotasi: refresh token lama langsung dicabut, yang baru diterbitkan.
    stored.revoked_at = now_utc()
    db.commit()
    return _issue_tokens(db, user, role)


@router.post("/logout")
def logout(data: LogoutRequest, db: Session = Depends(get_db)):
    stored = db.scalar(
        select(RefreshToken).where(RefreshToken.token_hash == hash_token(data.refresh_token))
    )
    if stored is not None and stored.revoked_at is None:
        stored.revoked_at = now_utc()
        db.commit()
    return {"message": "Berhasil keluar."}


@router.get("/me", response_model=UserOut)
def me(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    role = _pick_role(get_role_names(db, user.id))
    if role is None:
        raise HTTPException(
            status_code=403,
            detail="Akun ini hanya dapat digunakan di panel web.",
        )
    return UserOut(id=user.id, name=user.name, email=user.email, role=role)

@router.post("/change-password")
def change_password(
    data: ChangePasswordRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    errors: dict[str, list[str]] = {}
    if not verify_password(data.current_password, user.password):
        errors["current_password"] = ["Password lama tidak sesuai."]

    pw = data.new_password
    pw_errors: list[str] = []
    if len(pw) < 8:
        pw_errors.append("Password minimal 8 karakter.")
    if not (re.search(r"[a-z]", pw) and re.search(r"[A-Z]", pw)):
        pw_errors.append("Password harus mengandung huruf besar dan huruf kecil.")
    if not re.search(r"\d", pw):
        pw_errors.append("Password harus mengandung minimal satu angka.")
    if pw != data.new_password_confirmation:
        pw_errors.append("Konfirmasi password tidak cocok.")
    if pw_errors:
        errors["new_password"] = pw_errors

    if errors:
        raise validation_error(errors)

    user.password = hash_password(pw)
    user.updated_at = now_wib()
    db.commit()
    return {"message": "Password berhasil diubah."}