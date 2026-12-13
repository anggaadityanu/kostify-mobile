from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import Setting

router = APIRouter(tags=["Umum"])

DEFAULT_TITLE = "Revolusi Cara Anda Mencari Tempat Tinggal"
DEFAULT_DESCRIPTION = (
    "Kostify adalah ekosistem digital inovatif yang dirancang khusus untuk memecahkan "
    "masalah pencarian dan pengelolaan kos serta kontrakan di Indonesia. Kami menjembatani "
    "kesenjangan antara pemilik properti dan penyewa melalui teknologi modern yang efisien "
    "dan transparan."
)


@router.get("/about")
def about(db: Session = Depends(get_db)):
    s = db.scalar(select(Setting).order_by(Setting.id).limit(1))
    return {
        "title": (s.about_title if s and s.about_title else DEFAULT_TITLE),
        "description": (s.about_description if s and s.about_description else DEFAULT_DESCRIPTION),
        "address": s.address if s else None,
        "phone": s.phone if s else None,
        "whatsapp": s.whatsapp if s else None,
        "email": s.email if s else None,
    }