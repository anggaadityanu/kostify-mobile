from fastapi import Depends, FastAPI
from sqlalchemy import text
from sqlalchemy.orm import Session
from strawberry.fastapi import GraphQLRouter
from pathlib import Path
from fastapi import HTTPException
from fastapi.responses import FileResponse
from .config import settings

from .database import get_db
from .gql.context import get_context
from .gql.schema import schema
from .routers import actions, auth, bookings, devices, payments, profile, social, about, invoice

app = FastAPI(title="Kostify Mobile API", version="0.3.0")

# REST: autentikasi, penulisan data, upload, webhook
app.include_router(auth.router)
app.include_router(profile.router)
app.include_router(bookings.router)
app.include_router(actions.router)
app.include_router(payments.router)
app.include_router(devices.router)
app.include_router(social.router)
app.include_router(about.router)
app.include_router(invoice.router)

# GraphQL: pembacaan data (satu alamat, klien memilih kolom yang diminta)
app.include_router(GraphQLRouter(schema, context_getter=get_context), prefix="/graphql")


@app.get("/")
def root():
    return {"app": "Kostify Mobile API", "status": "ok"}


@app.get("/health/db")
def health_db(db: Session = Depends(get_db)):
    """Cek koneksi ke database Kostify dengan menghitung baris tabel utama."""
    tables = ["users", "properties", "rooms", "bookings", "payments", "complaints"]
    rows = {t: db.execute(text(f"SELECT COUNT(*) FROM `{t}`")).scalar() for t in tables}
    return {"database": "connected", "rows": rows}

@app.get("/media/{file_path:path}")
def media(file_path: str):
    base = Path(settings.laravel_public_dir).resolve()
    target = (base / file_path).resolve()
    if base not in target.parents or not target.is_file():
        raise HTTPException(status_code=404, detail="File tidak ditemukan.")
    return FileResponse(target)