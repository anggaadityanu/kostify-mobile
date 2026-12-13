from io import BytesIO

from fastapi import APIRouter, Depends, HTTPException
from fastapi.responses import Response
from reportlab.lib.pagesizes import A4
from reportlab.pdfgen import canvas
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import require_role
from ..models import Payment, User

router = APIRouter(prefix="/payments", tags=["Invoice"])


def rupiah(n) -> str:
    return "Rp " + f"{int(n):,}".replace(",", ".")


@router.get("/{payment_id}/invoice")
def invoice_pdf(
    payment_id: int,
    user: User = Depends(require_role("tenant")),
    db: Session = Depends(get_db),
):
    payment = db.scalar(select(Payment).where(Payment.id == payment_id, Payment.deleted_at.is_(None)))
    if payment is None or payment.booking.tenant.user_id != user.id:
        raise HTTPException(status_code=404, detail="Tagihan tidak ditemukan.")

    booking = payment.booking
    room = booking.room
    prop = room.prop

    buf = BytesIO()
    pdf = canvas.Canvas(buf, pagesize=A4)
    w, h = A4
    y = h - 60

    pdf.setFont("Helvetica-Bold", 18)
    pdf.drawString(50, y, "INVOICE")
    pdf.setFont("Helvetica", 10)
    pdf.drawRightString(w - 50, y, f"No: {payment.invoice_number}")
    y -= 14
    pdf.drawRightString(w - 50, y, f"Jatuh tempo: {payment.due_date.strftime('%d-%m-%Y')}")
    y -= 14
    status = {"paid": "LUNAS", "unpaid": "BELUM BAYAR", "pending": "MENUNGGU", "overdue": "TERLAMBAT"}.get(payment.status, payment.status.upper())
    pdf.drawRightString(w - 50, y, f"Status: {status}")

    y -= 40
    pdf.setFont("Helvetica-Bold", 11)
    pdf.drawString(50, y, "Kost")
    pdf.setFont("Helvetica", 11)
    pdf.drawString(180, y, prop.name)
    y -= 18
    pdf.drawString(50, y, "Kamar")
    pdf.drawString(180, y, str(room.room_number))
    y -= 18
    pdf.drawString(50, y, "Kode booking")
    pdf.drawString(180, y, booking.booking_code)
    y -= 18
    pdf.drawString(50, y, "Alamat")
    pdf.drawString(180, y, prop.address or "-")

    y -= 40
    pdf.setLineWidth(0.5)
    pdf.line(50, y, w - 50, y)
    y -= 22
    pdf.setFont("Helvetica", 11)
    pdf.drawString(50, y, "Biaya sewa")
    pdf.drawRightString(w - 50, y, rupiah(payment.amount))
    y -= 18
    pdf.drawString(50, y, "Denda")
    pdf.drawRightString(w - 50, y, rupiah(payment.fine_amount))
    y -= 8
    pdf.line(50, y, w - 50, y)
    y -= 20
    pdf.setFont("Helvetica-Bold", 12)
    pdf.drawString(50, y, "Total")
    pdf.drawRightString(w - 50, y, rupiah(payment.total_amount))

    pdf.setFont("Helvetica", 9)
    pdf.drawString(50, 60, "Dokumen ini dibuat otomatis oleh Kostify.")
    pdf.showPage()
    pdf.save()

    return Response(
        content=buf.getvalue(),
        media_type="application/pdf",
        headers={"Content-Disposition": f'inline; filename="invoice-{payment.invoice_number}.pdf"'},
    )