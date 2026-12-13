from datetime import date

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import require_role
from ..errors import validation_error
from ..models import Booking, Room, Tenant, User, get_user_ids_with_role
from ..notify import notify_database
from ..schemas import BookingCreate, BookingCreated
from ..security import now_wib

router = APIRouter(tags=["Booking"])


def _next_booking_code(db: Session, year: int) -> str:
    """Format sama dengan Booking::generateCode() di Laravel: BK-2026-001."""
    count = db.scalar(
        select(func.count(Booking.id)).where(
            Booking.deleted_at.is_(None),
            func.year(Booking.created_at) == year,
        )
    ) or 0
    seq = count + 1
    while True:
        code = f"BK-{year}-{seq:03d}"
        if db.scalar(select(Booking.id).where(Booking.booking_code == code)) is None:
            return code
        seq += 1


@router.post("/bookings", response_model=BookingCreated, status_code=201)
def create_booking(
    data: BookingCreate,
    user: User = Depends(require_role("tenant")),
    db: Session = Depends(get_db),
):
    tenant = db.scalar(
        select(Tenant).where(Tenant.user_id == user.id, Tenant.deleted_at.is_(None))
    )
    if tenant is None:
        raise HTTPException(status_code=409, detail="Lengkapi profil dulu sebelum booking!")

    # ----- Validasi input (pesan sama dengan web) -----
    errors: dict[str, list[str]] = {}
    now = now_wib()
    check_in: date | None = None

    raw_date = data.check_in_date.strip()
    if not raw_date:
        errors["check_in_date"] = ["Tanggal masuk wajib diisi."]
    else:
        try:
            check_in = date.fromisoformat(raw_date)
        except ValueError:
            errors["check_in_date"] = ["Format tanggal masuk tidak valid (YYYY-MM-DD)."]
        else:
            if check_in < now.date():
                errors["check_in_date"] = ["Tanggal masuk tidak boleh kurang dari hari ini."]

    if data.duration_months is None:
        errors["duration_months"] = ["Durasi sewa wajib diisi."]
    elif not 1 <= data.duration_months <= 24:
        errors["duration_months"] = ["Durasi sewa harus antara 1 sampai 24 bulan."]

    if data.notes and len(data.notes) > 1000:
        errors["notes"] = ["Catatan maksimal 1000 karakter."]

    if errors:
        raise validation_error(errors)

    # ----- Kunci baris kamar agar dua booking bersamaan tidak bisa lolos -----
    room = db.scalars(
        select(Room)
        .where(Room.id == data.room_id, Room.deleted_at.is_(None))
        .with_for_update()
    ).first()
    if room is None or room.status != "available" or room.prop.deleted_at is not None:
        raise HTTPException(status_code=409, detail="Kamar tidak tersedia!")

    # ----- Buat booking (status pending) + tandai kamar 'booked' -----
    booking = Booking(
        booking_code=_next_booking_code(db, now.year),
        room_id=room.id,
        tenant_id=tenant.id,
        check_in_date=check_in,
        check_out_date=None,
        duration_months=data.duration_months,
        total_price=room.price_monthly * data.duration_months,
        status="pending",
        notes=(data.notes or "").strip() or None,
        created_at=now,
        updated_at=now,
    )
    db.add(booking)
    room.status = "booked"
    room.updated_at = now

    # ----- Notifikasi ke semua super_admin + pemilik properti (seperti di web) -----
    recipients = get_user_ids_with_role(db, "super_admin")
    if room.prop.user_id:
        recipients.append(room.prop.user_id)
    notify_database(
        db,
        recipients,
        "App\\Notifications\\NewBookingNotification",
        {
            "title": "Booking Baru Masuk",
            "message": (
                f"{user.name} memesan kamar {room.room_number} di "
                f"{room.prop.name} ({data.duration_months} bulan)"
            ),
            "url": "/admin/bookings",
            "icon": "heroicon-o-calendar-days",
        },
    )

    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="Terjadi bentrok data. Silakan coba lagi.",
        )

    return BookingCreated(
        id=booking.id,
        booking_code=booking.booking_code,
        status=booking.status,
        room_id=room.id,
        check_in_date=check_in,
        duration_months=booking.duration_months,
        total_price=int(booking.total_price),
        message=(
            "Booking berhasil dibuat! Mohon tunggu, admin akan memverifikasi booking kamu. "
            "Tagihan akan muncul setelah disetujui."
        ),
    )