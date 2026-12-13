import json
import uuid

from sqlalchemy.orm import Session

from .models import LARAVEL_USER_TYPE, Notification
from .security import now_wib


def notify_database(db: Session, user_ids, notification_type: str, data: dict) -> None:
    """Menulis baris ke tabel notifications seperti Notification::via('database') di Laravel."""
    now = now_wib()
    for uid in dict.fromkeys(user_ids):  # hilangkan duplikat, urutan tetap
        db.add(
            Notification(
                id=str(uuid.uuid4()),
                type=notification_type,
                notifiable_type=LARAVEL_USER_TYPE,
                notifiable_id=uid,
                data=json.dumps(data),
                read_at=None,
                created_at=now,
                updated_at=now,
            )
        )