import json
import strawberry
from sqlalchemy import func, select
from sqlalchemy.orm import contains_eager, joinedload
from strawberry.types import Info

from ..models import (
    Booking,
    Complaint,
    ComplaintMessage,
    Payment,
    Property,
    Room,
    Setting,
    Tenant,
    get_roles_for_users,
    Notification,
    LARAVEL_USER_TYPE,
)
from .context import GQLContext, IsAuthenticated, IsTenant
from .tenant_types import (
    BookingType,
    ComplaintType,
    MessageType,
    PaymentPage,
    TenantDashboard,
    ProfileType,
    to_booking_type,
    to_complaint_type,
    to_message_type,
    to_payment_type,
    to_profile_type,
    NotificationType,
)


def _tenant_of(db, user_id: int) -> Tenant | None:
    return db.scalar(
        select(Tenant).where(Tenant.user_id == user_id, Tenant.deleted_at.is_(None))
    )


def _bookings_stmt(tenant_id: int):
    return (
        select(Booking)
        .options(joinedload(Booking.room).joinedload(Room.prop).joinedload(Property.owner))
        .where(Booking.tenant_id == tenant_id, Booking.deleted_at.is_(None))
        .order_by(Booking.created_at.desc(), Booking.id.desc())
    )


def _payments_stmt(tenant_id: int):
    """Tagihan milik penyewa (booking-nya belum dihapus), seperti whereHas di web."""
    return (
        select(Payment)
        .join(Booking, Booking.id == Payment.booking_id)
        .options(
            contains_eager(Payment.booking).joinedload(Booking.room).joinedload(Room.prop)
        )
        .where(
            Booking.tenant_id == tenant_id,
            Booking.deleted_at.is_(None),
            Payment.deleted_at.is_(None),
        )
    )


def _complaints_stmt(tenant_id: int):
    return (
        select(Complaint)
        .options(joinedload(Complaint.room).joinedload(Room.prop))
        .where(Complaint.tenant_id == tenant_id, Complaint.deleted_at.is_(None))
    )


@strawberry.type
class TenantQuery:
    @strawberry.field(permission_classes=[IsTenant])
    def tenant_dashboard(self, info: Info[GQLContext, None]) -> TenantDashboard:
        """Semua data layar Dashboard penyewa dalam SATU request."""
        db = info.context.db
        tenant = _tenant_of(db, info.context.user.id)

        if tenant is None:  # profil belum dilengkapi
            return TenantDashboard(
                profile_complete=False,
                has_overdue=False,
                contact_phone=None,
                active_booking=None,
                pending_bookings=[],
                current_payment=None,
                last_paid_payment=None,
                latest_payments=[],
                open_complaints=[],
                open_complaint_count=0,
            )

        active = db.scalars(
            _bookings_stmt(tenant.id).where(Booking.status == "active")
        ).unique().first()
        pending = db.scalars(
            _bookings_stmt(tenant.id).where(Booking.status.in_(["pending", "approved"]))
        ).unique().all()

        unpaid = db.scalars(
            _payments_stmt(tenant.id)
            .where(Payment.status.in_(["unpaid", "overdue"]))
            .order_by(Payment.due_date.asc())
        ).unique().all()
        paid = db.scalars(
            _payments_stmt(tenant.id)
            .where(Payment.status == "paid")
            .order_by(Payment.paid_date.desc())
            .limit(5)
        ).unique().all()

        latest = sorted([*paid, *unpaid], key=lambda p: p.due_date, reverse=True)[:5]

        open_complaints = db.scalars(
            _complaints_stmt(tenant.id)
            .where(Complaint.status.in_(["open", "in_progress"]))
            .order_by(Complaint.created_at.desc(), Complaint.id.desc())
        ).unique().all()

        phone = db.scalar(select(Setting.phone).order_by(Setting.id).limit(1))

        return TenantDashboard(
            profile_complete=True,
            has_overdue=any(p.status == "overdue" for p in unpaid),
            contact_phone=phone,
            active_booking=to_booking_type(active) if active else None,
            pending_bookings=[to_booking_type(b) for b in pending],
            current_payment=to_payment_type(unpaid[0]) if unpaid else None,
            last_paid_payment=to_payment_type(paid[0]) if paid else None,
            latest_payments=[to_payment_type(p) for p in latest],
            open_complaints=[to_complaint_type(c) for c in open_complaints],
            open_complaint_count=len(open_complaints),
        )

    @strawberry.field(permission_classes=[IsTenant])
    def my_profile(self, info: Info[GQLContext, None]) -> ProfileType | None:
        tenant = _tenant_of(info.context.db, info.context.user.id)
        return to_profile_type(tenant) if tenant else None

    @strawberry.field(permission_classes=[IsTenant])
    def my_bookings(
        self,
        info: Info[GQLContext, None],
        status: list[str] | None = None,
    ) -> list[BookingType]:
        db = info.context.db
        tenant = _tenant_of(db, info.context.user.id)
        if tenant is None:
            return []
        stmt = _bookings_stmt(tenant.id)
        if status:
            stmt = stmt.where(Booking.status.in_(status))
        return [to_booking_type(b) for b in db.scalars(stmt).unique().all()]

    @strawberry.field(permission_classes=[IsTenant])
    def my_payments(
        self,
        info: Info[GQLContext, None],
        limit: int = 10,
        offset: int = 0,
    ) -> PaymentPage:
        db = info.context.db
        limit = max(1, min(limit, 50))
        offset = max(0, offset)
        tenant = _tenant_of(db, info.context.user.id)
        if tenant is None:
            return PaymentPage(
                items=[], total=0, has_more=False,
                unpaid_count=0, pending_count=0, paid_count=0,
            )

        base = _payments_stmt(tenant.id)

        # Hitung jumlah per status (untuk 3 kartu ringkasan di tab Tagihan)
        counts = dict(
            db.execute(
                select(Payment.status, func.count())
                .join(Booking, Booking.id == Payment.booking_id)
                .where(
                    Booking.tenant_id == tenant.id,
                    Booking.deleted_at.is_(None),
                    Payment.deleted_at.is_(None),
                )
                .group_by(Payment.status)
            ).all()
        )
        total = sum(counts.values())

        rows = db.scalars(
            base.order_by(Payment.created_at.desc(), Payment.id.desc())
            .limit(limit)
            .offset(offset)
        ).unique().all()

        return PaymentPage(
            items=[to_payment_type(p) for p in rows],
            total=total,
            has_more=offset + len(rows) < total,
            unpaid_count=counts.get("unpaid", 0),
            pending_count=counts.get("pending", 0),
            paid_count=counts.get("paid", 0),
        )

    @strawberry.field(permission_classes=[IsTenant])
    def my_complaints(self, info: Info[GQLContext, None]) -> list[ComplaintType]:
        db = info.context.db
        tenant = _tenant_of(db, info.context.user.id)
        if tenant is None:
            return []
        rows = db.scalars(
            _complaints_stmt(tenant.id).order_by(
                Complaint.created_at.desc(), Complaint.id.desc()
            )
        ).unique().all()
        return [to_complaint_type(c) for c in rows]

    @strawberry.field(permission_classes=[IsTenant])
    def complaint(self, info: Info[GQLContext, None], id: int) -> ComplaintType | None:
        db = info.context.db
        tenant = _tenant_of(db, info.context.user.id)
        if tenant is None:
            return None
        row = db.scalars(_complaints_stmt(tenant.id).where(Complaint.id == id)).unique().first()
        return to_complaint_type(row) if row else None

    @strawberry.field(permission_classes=[IsTenant])
    def complaint_messages(
        self,
        info: Info[GQLContext, None],
        complaint_id: int,
        after_id: int | None = None,
    ) -> list[MessageType]:
        """Pesan chat satu keluhan. Dengan after_id, hanya pesan yang lebih baru
        (dipakai polling 5 detik agar ringan)."""
        db = info.context.db
        me = info.context.user
        tenant = _tenant_of(db, me.id)
        if tenant is None:
            return []

        owned = db.scalar(
            select(Complaint.id).where(
                Complaint.id == complaint_id,
                Complaint.tenant_id == tenant.id,
                Complaint.deleted_at.is_(None),
            )
        )
        if owned is None:  # bukan keluhan miliknya
            return []

        stmt = (
            select(ComplaintMessage)
            .options(joinedload(ComplaintMessage.sender))
            .where(ComplaintMessage.complaint_id == complaint_id)
            .order_by(ComplaintMessage.id.asc())
        )
        if after_id is not None:
            stmt = stmt.where(ComplaintMessage.id > after_id)
        rows = db.scalars(stmt).unique().all()

        roles = get_roles_for_users(db, list({m.user_id for m in rows}))
        return [
            to_message_type(
                m,
                is_admin=bool(roles.get(m.user_id, set()) & {"super_admin", "owner"}),
                is_mine=m.user_id == me.id,
            )
            for m in rows
        ]

    @strawberry.field(permission_classes=[IsAuthenticated])
    def my_notifications(self, info: Info[GQLContext, None], limit: int = 30) -> list[NotificationType]:
        import json
        db = info.context.db
        limit = max(1, min(limit, 100))
        rows = db.scalars(
            select(Notification)
            .where(
                Notification.notifiable_id == info.context.user.id,
                Notification.notifiable_type == LARAVEL_USER_TYPE,
            )
            .order_by(Notification.created_at.desc())
            .limit(limit)
        ).all()
        return [
            NotificationType(
                id=n.id,
                title=json.loads(n.data).get("title", "Notifikasi"),
                message=json.loads(n.data).get("message", ""),
                url=json.loads(n.data).get("url"),
                read=n.read_at is not None,
                created_at=n.created_at,
            )
            for n in rows
        ]