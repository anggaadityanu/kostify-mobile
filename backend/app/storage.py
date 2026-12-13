import os
import secrets
from pathlib import Path

from .config import settings

MAX_IMAGE_BYTES = 2 * 1024 * 1024  # 2 MB, sama dengan aturan web (max:2048 KB)


def detect_image_ext(data: bytes) -> str | None:
    """Mengenali jenis gambar dari isi file (bukan dari nama/Content-Type)."""
    if data.startswith(b"\xff\xd8\xff"):
        return "jpg"
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return "png"
    if data[:6] in (b"GIF87a", b"GIF89a"):
        return "gif"
    if data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return "webp"
    return None


def save_image(subdir: str, data: bytes) -> str:
    """Simpan gambar ke storage/app/public/<subdir>/. Mengembalikan path relatif
    (format yang sama dengan hasil ->store() Laravel)."""
    ext = detect_image_ext(data)
    if ext is None:
        raise ValueError("bukan gambar")

    base = Path(settings.laravel_public_dir)
    rel = f"{subdir}/{secrets.token_hex(20)}.{ext}"

    # Buat folder bertingkat. Izin dibuka supaya PHP (www-data) juga bisa
    # menulis/menghapus file di dalamnya.
    current = base
    for part in Path(subdir).parts:
        current = current / part
        if not current.exists():
            current.mkdir()
            os.chmod(current, 0o777)

    target = base / rel
    target.write_bytes(data)
    os.chmod(target, 0o666)
    return rel


def delete_file(rel: str | None) -> None:
    if not rel:
        return
    base = Path(settings.laravel_public_dir).resolve()
    target = (base / rel).resolve()
    if base in target.parents and target.is_file():  # jangan keluar dari folder storage
        target.unlink()


def public_url(rel: str | None) -> str | None:
    if not rel:
        return None
    base = settings.storage_base_url.rstrip("/")
    return f"{base}/{rel.lstrip('/')}" if base else rel