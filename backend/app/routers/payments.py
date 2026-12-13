from fastapi import APIRouter, Depends, HTTPException, Request
import time
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import require_role
from ..midtrans import create_snap_transaction, valid_signature
from ..models import Booking, Payment, Room, Tenant, User, get_user_ids_with_role
from ..notify import notify_database
from ..security import now_wib
import hashlib
from ..config import settings
from ..midtrans import create_snap_transaction, valid_signature, get_transaction_status

router = APIRouter(tags=["Pembayaran"])

PAYABLE = ("unpaid", "overdue", "pending")


@router.post("/payments/{payment_id}/snap-token")
def snap_token(
    payment_id: int,
    user: User = Depends(require_role("tenant")),
    db: Session = Depends(get_db),
):
    tenant = db.scalar(select(Tenant).where(Tenant.user_id == user.id, Tenant.deleted_at.is_(None)))
    if tenant is None:
        raise HTTPException(status_code=409, detail="Lengkapi profil dulu!")

    payment = db.scalars(
        select(Payment)
        .join(Booking, Booking.id == Payment.booking_id)
        .where(
            Payment.id == payment_id,
            Booking.tenant_id == tenant.id,
            Payment.deleted_at.is_(None),
        )
    ).first()
    if payment is None:
        raise HTTPException(status_code=404, detail="Tagihan tidak ditemukan.")
    if payment.status not in PAYABLE:
        raise HTTPException(status_code=409, detail="Tagihan ini sudah lunas atau tidak bisa dibayar.")

    # order_id harus unik untuk setiap percobaan bayar.
    # Format: NOMOR-INVOICE-detik, misalnya INV-202612-BAYAR1-1734000000
    order_id = f"{payment.invoice_number}-{int(time.time())}"
    try:
        res = create_snap_transaction(
            order_id=order_id,
            gross_amount=int(payment.total_amount),
            name=user.name,
            email=user.email,
        )
    except Exception as e:
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=502, detail=f"Midtrans: {type(e).__name__}: {e}")

    return {"token": res["token"], "redirect_url": res["redirect_url"]}


@router.post("/midtrans/notification")
async def midtrans_notification(request: Request, db: Session = Depends(get_db)):
    """Webhook yang dipanggil Midtrans saat status transaksi berubah."""
    data = await request.json()

    raw_order = str(data.get("order_id", ""))
    raw_status = str(data.get("status_code", ""))
    raw_gross = str(data.get("gross_amount", ""))
    raw_sig = str(data.get("signature_key", ""))

    if not valid_signature(raw_order, raw_status, raw_gross, raw_sig):
        # Signature tidak cocok: jangan percaya body webhook.
        # Verifikasi langsung ke API Midtrans dengan server key.
        try:
            verified = get_transaction_status(raw_order)
        except Exception:
            raise HTTPException(status_code=403, detail="Signature tidak valid.")
        if str(verified.get("gross_amount", "")) != raw_gross:
            raise HTTPException(status_code=403, detail="Signature tidak valid.")
        data = verified  # pakai data dari Midtrans

    order_id = str(data.get("order_id", ""))
    payment = db.scalars(
        select(Payment)
        .where(Payment.invoice_number == order_id, Payment.deleted_at.is_(None))
        .with_for_update()
    ).first()
    # Jika order_id berakhiran -detik, cari nomor invoice aslinya
    if payment is None and "-" in order_id:
        base_invoice = order_id.rsplit("-", 1)[0]
        payment = db.scalars(
            select(Payment)
            .where(Payment.invoice_number == base_invoice, Payment.deleted_at.is_(None))
            .with_for_update()
        ).first()
    if payment is None:
        return {"message": "tagihan tidak ditemukan, diabaikan"}

    status = data.get("transaction_status")
    now = now_wib()
    payment.midtrans_transaction_id = data.get("transaction_id")
    # Kolom payment_method di database hanya menerima: transfer, qris, cash, midtrans.
    # Jenis pembayaran asli dari Midtrans (bank_transfer, qris, gopay, ...) disimpan di log.
    payment.payment_method = "midtrans"

    if status in ("capture", "settlement") and data.get("fraud_status", "accept") == "accept":
        if payment.status != "paid":
            payment.status = "paid"
            payment.paid_date = now.date()

            booking = payment.booking
            # Pembayaran pertama: booking disetujui -> aktif, kamar -> terisi (seperti web)
            if booking.status == "approved":
                booking.status = "active"
                booking.updated_at = now
                room = db.get(Room, booking.room_id)
                if room is not None:
                    room.status = "occupied"
                    room.updated_at = now

            tenant_user_id = booking.tenant.user_id
            notify_database(
                db,
                [tenant_user_id],
                "App\\Notifications\\PaymentSuccessNotification",
                {
                    "title": "Pembayaran Berhasil",
                    "message": f"Pembayaran tagihan {payment.invoice_number} sudah diterima.",
                    "url": "/payments",
                    "icon": "heroicon-o-check-circle",
                },
            )

            from ..push import send_push
            from ..models import DeviceToken

            tokens = list(db.scalars(
                select(DeviceToken.fcm_token).where(DeviceToken.user_id == tenant_user_id)
            ))
            send_push(tokens, "Pembayaran Berhasil", f"Tagihan {payment.invoice_number} sudah lunas.")
            
    elif status == "pending":
        if payment.status == "unpaid":
            payment.status = "pending"
    elif status in ("deny", "cancel", "expire"):
        if payment.status in ("pending",):
            payment.status = "unpaid"

    db.commit()
    return {"message": "ok"}