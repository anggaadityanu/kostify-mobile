from calendar import monthrange
from datetime import date, timedelta

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import get_current_user, require_role
from ..errors import validation_error
from ..models import (
    LARAVEL_USER_TYPE,
    Booking,
    Complaint,
    ComplaintMessage,
    Notification,
    Payment,
    Room,
    Tenant,
    User,
    get_user_ids_with_role,
)
from ..notify import notify_database
from ..schemas import (
    ComplaintCreate,
    ComplaintCreated,
    MessageCreate,
    MessageOut,
    RenewalCreate,
    RenewalCreated,
)
from ..security import now_wib

router = APIRouter(tags=["Penyewa - Perpanjangan & Keluhan"])

CATEGORIES = {"electrical", "plumbing", "furniture", "cleanliness", "security", "other"}
PRIORITIES = {"low", "medium", "high"}
RENEWED_TYPE = "App\\Notifications\\BookingRenewedNotification"
COMPLAINT_TYPE = "App\\Notifications\\NewComplaintNotification"


def _tenant_or_409(db: Session, user: User) -> Tenant:
    tenant = db.scalar(
        select(Tenant).where(Tenant.user_id == user.id, Tenant.deleted_at.is_(None))
    )
    if tenant is None:
        raise HTTPException(status_code=409, detail="Lengkapi profil dulu!")
    return tenant


def _admin_ids(db: Session, owner_id: int | None) -> list[int]:
    """Super admin + pemilik properti, seperti penerima notifikasi di web."""
    ids = get_user_ids_with_role(db, "super_admin")
    if owner_id:
        ids.append(owner_id)
    return ids


def add_months(d: date, months: int) -> date:
    """Tambah bulan. Tanggal 31 Jan + 1 bulan menjadi 28/29 Feb."""
    y, m = divmod(d.month - 1 + months, 12)
    y += d.year
    m += 1
    return date(y, m, min(d.day, monthrange(y, m)[1]))


def _next_invoice_number(db: Session, now) -> str:
    prefix = f"INV-{now.year}{now.month:02d}-"
    count = db.scalar(
        select(func.count(Payment.id)).where(
            Payment.deleted_at.is_(None),
            func.year(Payment.created_at) == now.year,
            func.month(Payment.created_at) == now.month,
        )
    ) or 0
    seq = count + 1
    while db.scalar(select(Payment.id).where(Payment.invoice_number == f"{prefix}{seq:03d}")) is not None:
        seq += 1
    return f"{prefix}{seq:03d}"


def _next_ticket_number(db: Session, now) -> str:
    prefix = f"TKT-{now.year}-"
    count = db.scalar(
        select(func.count(Complaint.id)).where(
            Complaint.deleted_at.is_(None),
            func.year(Complaint.created_at) == now.year,
        )
    ) or 0
    seq = count + 1
    while db.scalar(select(Complaint.id).where(Complaint.ticket_number == f"{prefix}{seq:03d}")) is not None:
        seq += 1
    return f"{prefix}{seq:03d}"


# ---------- 1. Perpanjang sewa ----------
@router.post("/bookings/{booking_id}/renewals", response_model=RenewalCreated, status_code=201)
def renew_booking(
    booking_id: int,
    data: RenewalCreate,
    user: User = Depends(require_role("tenant")),
    db: Session = Depends(get_db),
):
    tenant = _tenant_or_409(db, user)

    errors: dict[str, list[str]] = {}
    extra = data.extra_months
    if extra is None:
        errors["extra_months"] = ["Durasi perpanjangan wajib diisi."]
    elif extra < 1:
        errors["extra_months"] = ["Minimal perpanjangan 1 bulan."]
    elif extra > 24:
        errors["extra_months"] = ["Maksimal perpanjangan 24 bulan sekaligus."]
    if errors:
        raise validation_error(errors)

    # Kunci baris booking agar dua perpanjangan bersamaan tidak saling menimpa
    booking = db.scalars(
        select(Booking)
        .where(
            Booking.id == booking_id,
            Booking.tenant_id == tenant.id,
            Booking.deleted_at.is_(None),
        )
        .with_for_update()
    ).first()
    if booking is None:
        raise HTTPException(status_code=404, detail="Booking tidak ditemukan.")
    if booking.status != "active":
        raise HTTPException(status_code=409, detail="Perpanjangan hanya untuk booking yang aktif.")

    now = now_wib()
    today = now.date()
    if booking.check_out_date is not None and booking.check_out_date < today:
        raise HTTPException(status_code=409, detail="Masa sewa sudah berakhir.")

    room = db.get(Room, booking.room_id)
    prop = room.prop
    extra_amount = int(room.price_monthly) * extra
    new_duration = booking.duration_months + extra
    new_check_out = add_months(booking.check_in_date, new_duration)

    # Booking langsung diperbarui (perilaku web)
    booking.duration_months = new_duration
    booking.total_price = int(booking.total_price) + extra_amount
    booking.check_out_date = new_check_out
    booking.updated_at = now

    # Tagihan perpanjangan (perilaku web: jatuh tempo 2 hari)
    invoice = Payment(
        invoice_number=_next_invoice_number(db, now),
        booking_id=booking.id,
        is_renewal=True,
        amount=extra_amount,
        fine_amount=0,
        total_amount=extra_amount,
        due_date=today + timedelta(days=2),
        paid_date=None,
        status="unpaid",
        created_at=now,
    )
    db.add(invoice)

    notify_database(
        db,
        _admin_ids(db, prop.user_id),
        RENEWED_TYPE,
        {
            "title": "Perpanjangan Sewa",
            "message": f"{user.name} memperpanjang sewa kamar {room.room_number} di {prop.name} selama {extra} bulan.",
            "url": "/admin/bookings",
            "icon": "heroicon-o-arrow-path",
        },
    )
    notify_database(
        db,
        [user.id],
        RENEWED_TYPE,
        {
            "title": "Perpanjangan Sewa Berhasil",
            "message": f"Sewa kamu untuk kamar {room.room_number} berhasil diperpanjang {extra} bulan. Cek tagihan baru di halaman Tagihan.",
            "url": "/payments",
            "icon": "heroicon-o-arrow-path",
        },
    )

    db.commit()
    db.refresh(invoice)

    return RenewalCreated(
        booking_id=booking.id,
        booking_code=booking.booking_code,
        invoice_number=invoice.invoice_number,
        extra_months=extra,
        new_duration_months=new_duration,
        new_check_out_date=new_check_out,
        extra_amount=extra_amount,
        total_price=int(booking.total_price),
        message=f"Sewa berhasil diperpanjang {extra} bulan! Tagihan baru sudah muncul di halaman Tagihan.",
    )


# ---------- 2. Buat keluhan ----------
@router.post("/complaints", response_model=ComplaintCreated, status_code=201)
def create_complaint(
    data: ComplaintCreate,
    user: User = Depends(require_role("tenant")),
    db: Session = Depends(get_db),
):
    tenant = _tenant_or_409(db, user)

    errors: dict[str, list[str]] = {}
    title = data.title.strip()
    desc = data.description.strip()

    if not title:
        errors["title"] = ["Judul wajib diisi."]
    elif len(title) < 5:
        errors["title"] = ["Judul minimal 5 karakter."]
    elif len(title) > 255:
        errors["title"] = ["Judul maksimal 255 karakter."]

    if not desc:
        errors["description"] = ["Deskripsi wajib diisi."]
    elif len(desc) < 10:
        errors["description"] = ["Deskripsi minimal 10 karakter."]
    elif len(desc) > 2000:
        errors["description"] = ["Deskripsi maksimal 2000 karakter."]

    if data.category not in CATEGORIES:
        errors["category"] = ["Kategori wajib dipilih."]
    if data.priority not in PRIORITIES:
        errors["priority"] = ["Prioritas tidak valid."]

    # Hanya kamar dari booking aktif milik penyewa ini (seperti di web)
    booked_room = db.scalar(
        select(Booking.id).where(
            Booking.tenant_id == tenant.id,
            Booking.room_id == data.room_id,
            Booking.status == "active",
            Booking.deleted_at.is_(None),
        )
    )
    if booked_room is None:
        errors["room_id"] = ["Kamar harus berasal dari booking aktif kamu."]

    if errors:
        raise validation_error(errors)

    room = db.get(Room, data.room_id)
    now = now_wib()
    complaint = Complaint(
        ticket_number=_next_ticket_number(db, now),
        tenant_id=tenant.id,
        room_id=room.id,
        title=title,
        description=desc,
        category=data.category,
        priority=data.priority,
        status="open",
        created_at=now,
    )
    db.add(complaint)

    notify_database(
        db,
        _admin_ids(db, room.prop.user_id),
        COMPLAINT_TYPE,
        {
            "title": "Komplain Baru",
            "message": f"{user.name} mengajukan komplain {title} di kamar {room.room_number} ({room.prop.name}).",
            "url": "/admin/complaints",
            "icon": "heroicon-o-exclamation-triangle",
        },
    )

    db.commit()
    db.refresh(complaint)

    return ComplaintCreated(
        id=complaint.id,
        ticket_number=complaint.ticket_number,
        status=complaint.status,
        message="Komplain berhasil dikirim!",
    )


# ---------- 3. Kirim pesan chat ----------
@router.post("/complaints/{complaint_id}/messages", response_model=MessageOut, status_code=201)
def send_message(
    complaint_id: int,
    data: MessageCreate,
    user: User = Depends(require_role("tenant")),
    db: Session = Depends(get_db),
):
    tenant = _tenant_or_409(db, user)

    complaint = db.scalars(
        select(Complaint).where(
            Complaint.id == complaint_id,
            Complaint.tenant_id == tenant.id,
            Complaint.deleted_at.is_(None),
        )
    ).first()
    if complaint is None:
        raise HTTPException(status_code=404, detail="Komplain tidak ditemukan.")
    if complaint.status in ("resolved", "closed"):
        label = "diselesaikan" if complaint.status == "resolved" else "ditutup"
        raise HTTPException(
            status_code=409,
            detail=f"Komplain ini sudah {label}, percakapan dikunci.",
        )

    text = data.message.strip()
    if not text:
        raise validation_error({"message": ["Pesan tidak boleh kosong."]})
    if len(text) > 2000:
        raise validation_error({"message": ["Pesan maksimal 2000 karakter."]})

    msg = ComplaintMessage(
        complaint_id=complaint.id,
        user_id=user.id,
        message=text,
        created_at=now_wib(),
    )
    db.add(msg)
    db.commit()
    db.refresh(msg)

    return MessageOut(
        id=msg.id,
        complaint_id=msg.complaint_id,
        sender_name=user.name,
        is_admin=False,
        is_mine=True,
        message=msg.message,
        created_at=msg.created_at,
    )

@router.post("/notifications/read-all")
def mark_all_read(user=Depends(get_current_user), db: Session = Depends(get_db)):
    now = now_wib()
    rows = db.scalars(
        select(Notification).where(
            Notification.notifiable_id == user.id,
            Notification.notifiable_type == LARAVEL_USER_TYPE,
            Notification.read_at.is_(None),
        )
    ).all()
    for n in rows:
        n.read_at = now
    db.commit()
    return {"message": "ok", "updated": len(rows)}