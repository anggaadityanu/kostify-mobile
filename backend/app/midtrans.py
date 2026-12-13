import hashlib

import httpx

from .config import settings


def create_snap_transaction(order_id: str, gross_amount: int, name: str, email: str) -> dict:
    """Membuat transaksi Snap. Mengembalikan {'token': ..., 'redirect_url': ...}."""
    payload = {
        "transaction_details": {"order_id": order_id, "gross_amount": gross_amount},
        "customer_details": {"first_name": name, "email": email},
    }
    res = httpx.post(
        settings.midtrans_snap_url,
        json=payload,
        auth=(settings.midtrans_server_key, ""),  # Server Key sebagai username, password kosong
        timeout=15,
    )
    res.raise_for_status()
    return res.json()


def valid_signature(order_id: str, status_code: str, gross_amount: str, signature_key: str) -> bool:
    """Rumus resmi Midtrans: SHA512(order_id + status_code + gross_amount + server_key)."""
    raw = f"{order_id}{status_code}{gross_amount}{settings.midtrans_server_key}"
    return hashlib.sha512(raw.encode("utf-8")).hexdigest() == signature_key

def get_transaction_status(order_id: str) -> dict:
    """Mengambil status transaksi langsung dari Midtrans (diautentikasi server key)."""
    res = httpx.get(
        f"https://api.sandbox.midtrans.com/v2/{order_id}/status",
        auth=(settings.midtrans_server_key, ""),
        timeout=15,
    )
    res.raise_for_status()
    return res.json()