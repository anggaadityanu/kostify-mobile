from datetime import datetime
from decimal import Decimal

from sqlalchemy import (
    JSON,
    BigInteger,
    Boolean,
    Date,
    DateTime,
    ForeignKey,
    Integer,
    Numeric,
    String,
    Text,
    func,
    select,
)
from sqlalchemy.dialects.mysql import BIGINT
from sqlalchemy.orm import Mapped, Session, mapped_column, relationship

from .database import Base

# Nilai kolom model_type yang ditulis Spatie untuk model User Laravel
LARAVEL_USER_TYPE = "App\\Models\\User"


# ---------- Tabel milik Laravel (hanya dipetakan, tidak dibuat/diubah) ----------
class User(Base):
    __tablename__ = "users"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    name: Mapped[str] = mapped_column(String(255))
    email: Mapped[str] = mapped_column(String(255), unique=True)
    password: Mapped[str] = mapped_column(String(255))
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    avatar_url: Mapped[str | None] = mapped_column(String(255), nullable=True)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)


class Role(Base):
    __tablename__ = "roles"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    name: Mapped[str] = mapped_column(String(255))
    guard_name: Mapped[str] = mapped_column(String(255))


class ModelHasRole(Base):
    __tablename__ = "model_has_roles"

    role_id: Mapped[int] = mapped_column(ForeignKey("roles.id"), primary_key=True)
    model_type: Mapped[str] = mapped_column(String(255), primary_key=True)
    model_id: Mapped[int] = mapped_column(BigInteger, primary_key=True)


def get_role_names(db: Session, user_id: int) -> list[str]:
    """Daftar nama peran milik satu user (super_admin / owner / tenant)."""
    stmt = (
        select(Role.name)
        .join(ModelHasRole, ModelHasRole.role_id == Role.id)
        .where(
            ModelHasRole.model_type == LARAVEL_USER_TYPE,
            ModelHasRole.model_id == user_id,
        )
    )
    return list(db.scalars(stmt))


# ---------- Tabel milik API mobile (dikelola Alembic) ----------
class RefreshToken(Base):
    __tablename__ = "mobile_refresh_tokens"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    # users.id di Laravel bertipe BIGINT UNSIGNED, tipe kolom FK harus sama persis
    user_id: Mapped[int] = mapped_column(
        BIGINT(unsigned=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
    )
    token_hash: Mapped[str] = mapped_column(String(64), unique=True)
    expires_at: Mapped[datetime] = mapped_column(DateTime)
    revoked_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, server_default=func.now())


class DeviceToken(Base):
    __tablename__ = "mobile_device_tokens"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(BigInteger)
    fcm_token: Mapped[str] = mapped_column(String(255), unique=True)
    platform: Mapped[str] = mapped_column(String(20))
    last_used_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    
# ---------- Tabel Laravel untuk data kamar (hanya dibaca) ----------
class Property(Base):
    __tablename__ = "properties"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    user_id: Mapped[int] = mapped_column(BigInteger)  # pemilik
    name: Mapped[str] = mapped_column(String(255))
    type: Mapped[str] = mapped_column(String(30))  # kos_putra, kos_putri, kos_campur, kontrakan
    description: Mapped[str | None] = mapped_column(Text, nullable=True)
    address: Mapped[str] = mapped_column(String(255))
    province: Mapped[str | None] = mapped_column(String(255), nullable=True)
    city: Mapped[str | None] = mapped_column(String(255), nullable=True)
    district: Mapped[str | None] = mapped_column(String(255), nullable=True)
    latitude: Mapped[Decimal | None] = mapped_column(Numeric(10, 8), nullable=True)
    longitude: Mapped[Decimal | None] = mapped_column(Numeric(11, 8), nullable=True)
    google_maps_url: Mapped[str | None] = mapped_column(String(255), nullable=True)
    facilities: Mapped[list | None] = mapped_column(JSON, nullable=True)
    photos: Mapped[list | None] = mapped_column(JSON, nullable=True)
    status: Mapped[str] = mapped_column(String(20))  # active, inactive
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    # Pemilik properti (users.id). Hanya untuk dibaca.
    owner: Mapped["User"] = relationship(
        primaryjoin="Property.user_id == User.id",
        foreign_keys="[Property.user_id]",
        viewonly=True,
    )

    # Kamar pada properti ini (hanya dibaca)
    rooms: Mapped[list["Room"]] = relationship(viewonly=True)


class Room(Base):
    __tablename__ = "rooms"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    property_id: Mapped[int] = mapped_column(BigInteger, ForeignKey("properties.id"))
    room_number: Mapped[str] = mapped_column(String(255))
    type: Mapped[str] = mapped_column(String(30))  # standard, deluxe, vip
    description: Mapped[str | None] = mapped_column(Text, nullable=True)
    price_monthly: Mapped[Decimal] = mapped_column(Numeric(12, 2))
    price_yearly: Mapped[Decimal | None] = mapped_column(Numeric(12, 2), nullable=True)
    capacity: Mapped[int] = mapped_column(Integer)
    size: Mapped[Decimal | None] = mapped_column(Numeric(8, 2), nullable=True)
    facilities: Mapped[list | None] = mapped_column(JSON, nullable=True)
    photos: Mapped[list | None] = mapped_column(JSON, nullable=True)
    status: Mapped[str] = mapped_column(String(20))  # available, booked, occupied, maintenance
    created_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)

    prop: Mapped["Property"] = relationship()


# ---------- Tabel Laravel untuk data penyewa (hanya dibaca) ----------
class Tenant(Base):
    __tablename__ = "tenants"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    user_id: Mapped[int] = mapped_column(BigInteger)
    nik: Mapped[str] = mapped_column(String(16))
    phone: Mapped[str | None] = mapped_column(String(255), nullable=True)
    gender: Mapped[str] = mapped_column(String(10))
    occupation: Mapped[str | None] = mapped_column(String(255), nullable=True)
    emergency_contact_name: Mapped[str | None] = mapped_column(String(255), nullable=True)
    emergency_contact_phone: Mapped[str | None] = mapped_column(String(255), nullable=True)
    emergency_contact_relation: Mapped[str | None] = mapped_column(String(255), nullable=True)
    address_origin: Mapped[str | None] = mapped_column(Text, nullable=True)
    ktp_file: Mapped[str | None] = mapped_column(String(255), nullable=True)
    kk_file: Mapped[str | None] = mapped_column(String(255), nullable=True)
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    user: Mapped["User"] = relationship(
        primaryjoin="Tenant.user_id == User.id",
        foreign_keys="[Tenant.user_id]",
        viewonly=True,
    )


class Booking(Base):
    __tablename__ = "bookings"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    booking_code: Mapped[str] = mapped_column(String(255))
    room_id: Mapped[int] = mapped_column(BigInteger, ForeignKey("rooms.id"))
    tenant_id: Mapped[int] = mapped_column(BigInteger, ForeignKey("tenants.id"))
    check_in_date: Mapped[datetime] = mapped_column(Date)
    check_out_date: Mapped[datetime | None] = mapped_column(Date, nullable=True)
    duration_months: Mapped[int] = mapped_column(Integer)
    total_price: Mapped[Decimal] = mapped_column(Numeric(12, 2))
    status: Mapped[str] = mapped_column(String(20))  # pending, approved, active, completed, cancelled
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)

    room: Mapped["Room"] = relationship()
    tenant: Mapped["Tenant"] = relationship()


class Payment(Base):
    __tablename__ = "payments"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    invoice_number: Mapped[str] = mapped_column(String(255))
    booking_id: Mapped[int] = mapped_column(BigInteger, ForeignKey("bookings.id"))
    period_month: Mapped[int | None] = mapped_column(Integer, nullable=True)
    is_renewal: Mapped[bool] = mapped_column(Boolean, default=False)
    amount: Mapped[Decimal] = mapped_column(Numeric(12, 2))
    fine_amount: Mapped[Decimal] = mapped_column(Numeric(12, 2))
    total_amount: Mapped[Decimal] = mapped_column(Numeric(12, 2))
    due_date: Mapped[datetime] = mapped_column(Date)
    paid_date: Mapped[datetime | None] = mapped_column(Date, nullable=True)
    payment_method: Mapped[str | None] = mapped_column(String(30), nullable=True)
    midtrans_transaction_id: Mapped[str | None] = mapped_column(String(255), nullable=True)
    status: Mapped[str] = mapped_column(String(20))  # unpaid, pending, paid, overdue, cancelled
    created_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)

    booking: Mapped["Booking"] = relationship()


class Complaint(Base):
    __tablename__ = "complaints"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    ticket_number: Mapped[str] = mapped_column(String(255))
    tenant_id: Mapped[int] = mapped_column(BigInteger, ForeignKey("tenants.id"))
    room_id: Mapped[int] = mapped_column(BigInteger, ForeignKey("rooms.id"))
    title: Mapped[str] = mapped_column(String(255))
    description: Mapped[str] = mapped_column(Text)
    category: Mapped[str] = mapped_column(String(30))
    priority: Mapped[str] = mapped_column(String(20))  # low, medium, high
    status: Mapped[str] = mapped_column(String(20))  # open, in_progress, resolved, closed
    created_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)

    room: Mapped["Room"] = relationship()
    tenant: Mapped["Tenant"] = relationship()


class ComplaintMessage(Base):
    __tablename__ = "complaint_messages"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    complaint_id: Mapped[int] = mapped_column(BigInteger, ForeignKey("complaints.id"))
    user_id: Mapped[int] = mapped_column(BigInteger)
    message: Mapped[str] = mapped_column(Text)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)

    sender: Mapped["User"] = relationship(
        primaryjoin="ComplaintMessage.user_id == User.id",
        foreign_keys="[ComplaintMessage.user_id]",
        viewonly=True,
    )


class Setting(Base):
    __tablename__ = "settings"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    address: Mapped[str | None] = mapped_column(String(255), nullable=True)
    phone: Mapped[str | None] = mapped_column(String(255), nullable=True)
    whatsapp: Mapped[str | None] = mapped_column(String(255), nullable=True)
    email: Mapped[str | None] = mapped_column(String(255), nullable=True)
    about_title: Mapped[str | None] = mapped_column(String(255), nullable=True)
    about_description: Mapped[str | None] = mapped_column(Text, nullable=True)


def get_roles_for_users(db: Session, user_ids: list[int]) -> dict[int, set[str]]:
    """Peran banyak user sekaligus dalam satu query."""
    result: dict[int, set[str]] = {uid: set() for uid in user_ids}
    if not user_ids:
        return result
    stmt = (
        select(ModelHasRole.model_id, Role.name)
        .join(Role, Role.id == ModelHasRole.role_id)
        .where(
            ModelHasRole.model_type == LARAVEL_USER_TYPE,
            ModelHasRole.model_id.in_(user_ids),
        )
    )
    for uid, name in db.execute(stmt):
        result[uid].add(name)
    return result


class Notification(Base):
    """Tabel notifications bawaan Laravel (notifikasi database untuk lonceng di web)."""

    __tablename__ = "notifications"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    type: Mapped[str] = mapped_column(String(255))
    notifiable_type: Mapped[str] = mapped_column(String(255))
    notifiable_id: Mapped[int] = mapped_column(BigInteger)
    data: Mapped[str] = mapped_column(Text)
    read_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)


def get_user_ids_with_role(db: Session, role_name: str) -> list[int]:
    """Id semua user yang berperan tertentu (mis. super_admin)."""
    stmt = (
        select(ModelHasRole.model_id)
        .join(Role, Role.id == ModelHasRole.role_id)
        .where(
            Role.name == role_name,
            ModelHasRole.model_type == LARAVEL_USER_TYPE,
        )
    )
    return list(db.scalars(stmt))