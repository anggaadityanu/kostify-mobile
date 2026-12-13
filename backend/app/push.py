import firebase_admin
from firebase_admin import credentials, messaging

from .config import settings

_app = None


def _init():
    global _app
    if _app is None:
        cred = credentials.Certificate(settings.firebase_credentials)
        _app = firebase_admin.initialize_app(cred)


def send_push(tokens: list[str], title: str, body: str) -> None:
    """Kirim push ke daftar token FCM. Kegagalan tidak boleh menghentikan transaksi."""
    if not tokens:
        return
    try:
        _init()
        msg = messaging.MulticastMessage(
            tokens=tokens,
            notification=messaging.Notification(title=title, body=body),
            android=messaging.AndroidConfig(priority="high"),
        )
        messaging.send_each_for_multicast(msg)
        resp = messaging.send_each_for_multicast(msg)
        print(f"PUSH RESULT: success={resp.success_count} failure={resp.failure_count}", flush=True)
        for r in resp.responses:
            if not r.success:
                print(f"PUSH FAIL: {r.exception}", flush=True)
    except Exception as e:
        print(f"PUSH ERROR: {e}", flush=True)