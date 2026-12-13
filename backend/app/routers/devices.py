from datetime import datetime

from fastapi import APIRouter, Depends
from pydantic import BaseModel
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import get_current_user
from ..models import DeviceToken
from ..security import now_wib

router = APIRouter(tags=["Notifikasi Push"])


class DeviceIn(BaseModel):
    fcm_token: str
    platform: str = "android"


@router.post("/device-tokens", status_code=201)
def save_device(data: DeviceIn, user=Depends(get_current_user), db: Session = Depends(get_db)):
    now = now_wib()
    row = db.scalar(select(DeviceToken).where(DeviceToken.fcm_token == data.fcm_token))
    if row is None:
        row = DeviceToken(user_id=user.id, fcm_token=data.fcm_token, platform=data.platform, created_at=now)
        db.add(row)
    else:
        row.user_id = user.id
    row.last_used_at = now
    db.commit()
    return {"message": "ok"}