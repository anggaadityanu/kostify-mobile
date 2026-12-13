import hashlib
import secrets
from datetime import datetime, timedelta, timezone

import bcrypt
import jwt

from .config import settings

WIB = timezone(timedelta(hours=7))


def now_utc() -> datetime:
    """Waktu UTC tanpa info zona (cocok dengan kolom DATETIME)."""
    return datetime.now(timezone.utc).replace(tzinfo=None)


def now_wib() -> datetime:
    """Waktu WIB tanpa info zona. Laravel Kostify memakai Asia/Jakarta."""
    return datetime.now(WIB).replace(tzinfo=None)


def verify_password(plain: str, hashed: str) -> bool:
    """Laravel menyimpan hash bcrypt berawalan $2y$. Pustaka bcrypt Python memakai
    awalan $2b$ untuk algoritma yang sama, jadi awalannya disamakan dulu."""
    if hashed.startswith("$2y$"):
        hashed = "$2b$" + hashed[4:]
    try:
        return bcrypt.checkpw(plain.encode("utf-8"), hashed.encode("utf-8"))
    except ValueError:
        return False


def hash_password(plain: str) -> str:
    """Membuat hash bcrypt yang bisa dibaca Laravel (12 putaran, awalan $2y$).
    PHP hanya mengenali $2y$ sebagai bcrypt, jadi awalan $2b$ harus diganti."""
    hashed = bcrypt.hashpw(plain.encode("utf-8"), bcrypt.gensalt(rounds=12)).decode("utf-8")
    return "$2y$" + hashed[4:]


def create_access_token(user_id: int, role: str) -> tuple[str, int]:
    expires_in = settings.jwt_expire_minutes * 60
    now = datetime.now(timezone.utc)
    payload = {
        "sub": str(user_id),
        "role": role,
        "iat": now,
        "exp": now + timedelta(seconds=expires_in),
    }
    token = jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_algorithm)
    return token, expires_in


def decode_access_token(token: str) -> dict:
    return jwt.decode(token, settings.jwt_secret, algorithms=[settings.jwt_algorithm])


def new_refresh_token_value() -> str:
    """Token acak panjang yang dikirim ke aplikasi (bukan JWT)."""
    return secrets.token_urlsafe(48)


def hash_token(raw: str) -> str:
    """Yang disimpan di database hanya hash-nya (SHA-256)."""
    return hashlib.sha256(raw.encode("utf-8")).hexdigest()