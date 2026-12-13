import re

from fastapi import APIRouter, Depends, File, Form, UploadFile
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import require_role
from ..errors import validation_error
from ..models import Tenant, User
from ..schemas import ProfileOut
from ..security import now_wib
from ..storage import (
    MAX_IMAGE_BYTES,
    delete_file,
    detect_image_ext,
    public_url,
    save_image,
)

router = APIRouter(prefix="/profile", tags=["Profil Penyewa"])


def _read_image(upload: UploadFile | None, label: str, key: str, errors: dict) -> bytes | None:
    """Membaca & memeriksa file gambar (maks. 2 MB). Kesalahan dicatat di `errors`."""
    if upload is None or not upload.filename:
        return None
    data = upload.file.read(MAX_IMAGE_BYTES + 1)
    if len(data) > MAX_IMAGE_BYTES:
        errors[key] = [f"File {label} maksimal 2MB."]
        return None
    if detect_image_ext(data) is None:
        errors[key] = [f"File {label} harus berupa gambar."]
        return None
    return data


def _to_out(t: Tenant) -> ProfileOut:
    return ProfileOut(
        id=t.id,
        nik=t.nik,
        phone=t.phone,
        gender=t.gender,
        occupation=t.occupation,
        address_origin=t.address_origin,
        emergency_contact_name=t.emergency_contact_name,
        emergency_contact_phone=t.emergency_contact_phone,
        emergency_contact_relation=t.emergency_contact_relation,
        ktp_url=public_url(t.ktp_file),
        kk_url=public_url(t.kk_file),
    )


@router.put("", response_model=ProfileOut)
def save_profile(
    nik: str = Form(""),
    phone: str = Form(""),
    gender: str = Form(""),
    occupation: str = Form(""),
    address_origin: str = Form(""),
    emergency_contact_name: str = Form(""),
    emergency_contact_phone: str = Form(""),
    emergency_contact_relation: str = Form(""),
    ktp_file: UploadFile | None = File(None),
    kk_file: UploadFile | None = File(None),
    user: User = Depends(require_role("tenant")),
    db: Session = Depends(get_db),
):
    """Buat atau perbarui profil penyewa (setara updateOrCreate di web)."""
    errors: dict[str, list[str]] = {}
    nik = nik.strip()
    phone = phone.strip()

    if not nik:
        errors["nik"] = ["NIK wajib diisi."]
    elif not re.fullmatch(r"\d{16}", nik):
        errors["nik"] = ["NIK harus 16 digit."]
    elif db.scalar(select(Tenant.id).where(Tenant.nik == nik, Tenant.user_id != user.id)):
        errors["nik"] = ["NIK sudah terdaftar pada akun lain."]

    if not phone:
        errors["phone"] = ["No. HP wajib diisi."]
    elif len(phone) < 10:
        errors["phone"] = ["No. HP minimal 10 karakter."]

    if not gender.strip():
        errors["gender"] = ["Jenis kelamin wajib dipilih."]
    elif gender not in ("male", "female"):
        errors["gender"] = ["Jenis kelamin tidak valid."]

    if not emergency_contact_name.strip():
        errors["emergency_contact_name"] = ["Nama kontak darurat wajib diisi."]
    if not emergency_contact_phone.strip():
        errors["emergency_contact_phone"] = ["No. HP kontak darurat wajib diisi."]
    if not emergency_contact_relation.strip():
        errors["emergency_contact_relation"] = ["Hubungan kontak darurat wajib diisi."]

    ktp_data = _read_image(ktp_file, "KTP", "ktp_file", errors)
    kk_data = _read_image(kk_file, "KK", "kk_file", errors)

    if errors:
        raise validation_error(errors)

    tenant = db.scalar(
        select(Tenant).where(Tenant.user_id == user.id, Tenant.deleted_at.is_(None))
    )
    old_ktp = tenant.ktp_file if tenant else None
    old_kk = tenant.kk_file if tenant else None

    saved: list[str] = []  # file baru, dibuang kalau penyimpanan database gagal
    try:
        new_ktp = save_image("tenant-documents/ktp", ktp_data) if ktp_data else old_ktp
        if ktp_data:
            saved.append(new_ktp)
        new_kk = save_image("tenant-documents/kk", kk_data) if kk_data else old_kk
        if kk_data:
            saved.append(new_kk)

        now = now_wib()
        if tenant is None:
            tenant = Tenant(user_id=user.id, created_at=now)
            db.add(tenant)
        tenant.nik = nik
        tenant.phone = phone
        tenant.gender = gender
        tenant.occupation = occupation.strip() or None
        tenant.address_origin = address_origin.strip() or None
        tenant.emergency_contact_name = emergency_contact_name.strip()
        tenant.emergency_contact_phone = emergency_contact_phone.strip()
        tenant.emergency_contact_relation = emergency_contact_relation.strip()
        tenant.ktp_file = new_ktp
        tenant.kk_file = new_kk
        tenant.updated_at = now
        db.commit()
    except IntegrityError:
        db.rollback()
        for rel in saved:
            delete_file(rel)
        raise validation_error({"nik": ["NIK sudah terdaftar pada akun lain."]})
    except Exception:
        db.rollback()
        for rel in saved:
            delete_file(rel)
        raise

    # File lama dibuang hanya setelah data baru tersimpan
    if ktp_data:
        delete_file(old_ktp)
    if kk_data:
        delete_file(old_kk)

    db.refresh(tenant)
    return _to_out(tenant)