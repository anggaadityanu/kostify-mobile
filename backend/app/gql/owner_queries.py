from datetime import date, datetime

import strawberry
from sqlalchemy import func, select
from sqlalchemy.orm import joinedload, selectinload
from strawberry.types import Info

from ..models import (
    Booking,
    Complaint,
    ComplaintMessage,
    Payment,
    Property,
    Room,
    Tenant,
    get_roles_for_users,
)
from ..security import WIB
from .context import GQLContext, IsOwner
from .owner_types import (
    MonthStatType,
    OwnerBookingPage,
    OwnerComplaintType,
    OwnerDashboard,
    OwnerPaymentPage,
    OwnerPropertyType,
    to_owner_booking_type,
    to_owner_complaint_type,
    to_owner_payment_type,
    to_owner_property_type,
)
from .tenant_types import MessageType, to_message_type

MONTHS_ID = ["Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des"]


# ---------- Pagar kepemilikan: semua data owner berasal dari properti miliknya ----------
def _room_ids(owner_id: int):
    props = select(Property.id).where(
        Property.user_id == owner_id, Property.deleted_at.is_(None)
    )
    return select(Room.id).where(Room.property_id.in_(props), Room.deleted_at.is_(None))


def _booking_ids(owner_id: int):
    return select(Booking.id).where(
        Booking.deleted_at.is_(None), Booking.room_id.in_(_room_ids(owner_id))
    )


def _today() -> date:
    return datetime.now(WIB).date()


def _next_month(y: int, m: int) -> tuple[int, int]:
    return (y + 1, 1) if m == 12 else (y, m + 1)


def _last_6_months(today: date) -> list[tuple[int, int]]:
    result = []
    for i in range(5, -1, -1):
        y, m = today.year, today.month - i
        while m <= 0:
            m += 12
            y -= 1
        result.append((y, m))
    return result


def _revenue_in_month(db, owner_id: int, y: int, m: int) -> int:
    ny, nm = _next_month(y, m)
    total = db.scalar(
        select(func.coalesce(func.sum(Payment.total_amount), 0)).where(
            Payment.deleted_at.is_(None),
            Payment.status == "paid",
            Payment.paid_date >= date(y, m, 1),
            Payment.paid_date < date(ny, nm, 1),
            Payment.booking_id.in_(_booking_ids(owner_id)),
        )
    )
    return int(total or 0)


def _booking_options():
    return (
        joinedload(Booking.room).joinedload(Room.prop).joinedload(Property.owner),
        joinedload(Booking.tenant).joinedload(Tenant.user),
    )


def _payment_options():
    return (
        joinedload(Payment.booking).options(
            joinedload(Booking.room).joinedload(Room.prop),
            joinedload(Booking.tenant).joinedload(Tenant.user),
        ),
    )


def _complaint_options():
    return (
        joinedload(Complaint.room).joinedload(Room.prop),
        joinedload(Complaint.tenant).joinedload(Tenant.user),
    )


@strawberry.type
class OwnerQuery:
    @strawberry.field(permission_classes=[IsOwner])
    def owner_dashboard(self, info: Info[GQLContext, None]) -> OwnerDashboard:
        """Semua data layar Dashboard owner dalam satu request."""
        db = info.context.db
        uid = info.context.user.id
        today = _today()

        total_properties = db.scalar(
            select(func.count(Property.id)).where(
                Property.user_id == uid, Property.deleted_at.is_(None)
            )
        ) or 0

        room_counts = dict(
            db.execute(
                select(Room.status, func.count())
                .where(Room.id.in_(_room_ids(uid)))
                .group_by(Room.status)
            ).all()
        )
        total_rooms = sum(room_counts.values())
        occupied = room_counts.get("occupied", 0)
        occupancy = round(occupied / total_rooms * 100, 1) if total_rooms else 0.0

        def booking_count(status: str) -> int:
            return db.scalar(
                select(func.count(Booking.id)).where(
                    Booking.deleted_at.is_(None),
                    Booking.status == status,
                    Booking.room_id.in_(_room_ids(uid)),
                )
            ) or 0

        overdue_count = db.scalar(
            select(func.count(Payment.id)).where(
                Payment.deleted_at.is_(None),
                Payment.status == "overdue",
                Payment.booking_id.in_(_booking_ids(uid)),
            )
        ) or 0

        # Grafik 6 bulan: pendapatan (paid) dan jumlah booking baru per bulan
        months = _last_6_months(today)
        fy, fm = months[0]
        rev_rows = db.execute(
            select(
                func.year(Payment.paid_date),
                func.month(Payment.paid_date),
                func.sum(Payment.total_amount),
            )
            .where(
                Payment.deleted_at.is_(None),
                Payment.status == "paid",
                Payment.paid_date >= date(fy, fm, 1),
                Payment.booking_id.in_(_booking_ids(uid)),
            )
            .group_by(func.year(Payment.paid_date), func.month(Payment.paid_date))
        ).all()
        revenue = {(int(y), int(m)): int(s or 0) for y, m, s in rev_rows}

        book_rows = db.execute(
            select(
                func.year(Booking.created_at),
                func.month(Booking.created_at),
                func.count(Booking.id),
            )
            .where(
                Booking.deleted_at.is_(None),
                Booking.created_at >= datetime(fy, fm, 1),
                Booking.room_id.in_(_room_ids(uid)),
            )
            .group_by(func.year(Booking.created_at), func.month(Booking.created_at))
        ).all()
        booked = {(int(y), int(m)): int(c) for y, m, c in book_rows}

        series = [
            MonthStatType(
                label=MONTHS_ID[m - 1],
                year=y,
                month=m,
                revenue=revenue.get((y, m), 0),
                bookings=booked.get((y, m), 0),
            )
            for y, m in months
        ]

        overdue_rows = db.scalars(
            select(Payment)
            .options(*_payment_options())
            .where(
                Payment.deleted_at.is_(None),
                Payment.status == "overdue",
                Payment.booking_id.in_(_booking_ids(uid)),
            )
            .order_by(Payment.due_date.asc())
            .limit(5)
        ).unique().all()

        return OwnerDashboard(
            total_properties=total_properties,
            total_rooms=total_rooms,
            available_rooms=room_counts.get("available", 0),
            occupied_rooms=occupied,
            booked_rooms=room_counts.get("booked", 0),
            maintenance_rooms=room_counts.get("maintenance", 0),
            occupancy_rate=occupancy,
            total_tenants=booking_count("active"),
            pending_bookings=booking_count("pending"),
            monthly_revenue=_revenue_in_month(db, uid, today.year, today.month),
            overdue_count=overdue_count,
            revenue_by_month=series,
            overdue_payments=[to_owner_payment_type(p) for p in overdue_rows],
        )

    @strawberry.field(permission_classes=[IsOwner])
    def owner_properties(self, info: Info[GQLContext, None]) -> list[OwnerPropertyType]:
        db = info.context.db
        rows = db.scalars(
            select(Property)
            .options(selectinload(Property.rooms.and_(Room.deleted_at.is_(None))))
            .where(
                Property.user_id == info.context.user.id,
                Property.deleted_at.is_(None),
            )
            .order_by(Property.name)
        ).unique().all()
        return [to_owner_property_type(p) for p in rows]

    @strawberry.field(permission_classes=[IsOwner])
    def owner_bookings(
        self,
        info: Info[GQLContext, None],
        status: list[str] | None = None,
        limit: int = 10,
        offset: int = 0,
    ) -> OwnerBookingPage:
        db = info.context.db
        uid = info.context.user.id
        limit = max(1, min(limit, 50))
        offset = max(0, offset)

        conds = [Booking.deleted_at.is_(None), Booking.room_id.in_(_room_ids(uid))]
        if status:
            conds.append(Booking.status.in_(status))

        total = db.scalar(select(func.count(Booking.id)).where(*conds)) or 0
        rows = db.scalars(
            select(Booking)
            .options(*_booking_options())
            .where(*conds)
            .order_by(Booking.created_at.desc(), Booking.id.desc())
            .limit(limit)
            .offset(offset)
        ).unique().all()
        return OwnerBookingPage(
            items=[to_owner_booking_type(b) for b in rows],
            total=total,
            has_more=offset + len(rows) < total,
        )

    @strawberry.field(permission_classes=[IsOwner])
    def owner_payments(
        self,
        info: Info[GQLContext, None],
        status: list[str] | None = None,
        limit: int = 10,
        offset: int = 0,
    ) -> OwnerPaymentPage:
        db = info.context.db
        uid = info.context.user.id
        limit = max(1, min(limit, 50))
        offset = max(0, offset)
        today = _today()

        base = [
            Payment.deleted_at.is_(None),
            Payment.booking_id.in_(_booking_ids(uid)),
        ]
        counts = dict(
            db.execute(
                select(Payment.status, func.count()).where(*base).group_by(Payment.status)
            ).all()
        )

        conds = list(base)
        if status:
            conds.append(Payment.status.in_(status))
        total = db.scalar(select(func.count(Payment.id)).where(*conds)) or 0

        rows = db.scalars(
            select(Payment)
            .options(*_payment_options())
            .where(*conds)
            .order_by(Payment.due_date.desc(), Payment.id.desc())
            .limit(limit)
            .offset(offset)
        ).unique().all()

        return OwnerPaymentPage(
            items=[to_owner_payment_type(p) for p in rows],
            total=total,
            has_more=offset + len(rows) < total,
            paid_count=counts.get("paid", 0),
            waiting_count=counts.get("unpaid", 0) + counts.get("pending", 0),
            overdue_count=counts.get("overdue", 0),
            monthly_revenue=_revenue_in_month(db, uid, today.year, today.month),
        )

    @strawberry.field(permission_classes=[IsOwner])
    def owner_complaints(
        self,
        info: Info[GQLContext, None],
        status: list[str] | None = None,
    ) -> list[OwnerComplaintType]:
        db = info.context.db
        uid = info.context.user.id
        conds = [Complaint.deleted_at.is_(None), Complaint.room_id.in_(_room_ids(uid))]
        if status:
            conds.append(Complaint.status.in_(status))
        rows = db.scalars(
            select(Complaint)
            .options(*_complaint_options())
            .where(*conds)
            .order_by(Complaint.created_at.desc(), Complaint.id.desc())
        ).unique().all()
        return [to_owner_complaint_type(c) for c in rows]

    @strawberry.field(permission_classes=[IsOwner])
    def owner_complaint(
        self, info: Info[GQLContext, None], id: int
    ) -> OwnerComplaintType | None:
        db = info.context.db
        uid = info.context.user.id
        row = db.scalars(
            select(Complaint)
            .options(*_complaint_options())
            .where(
                Complaint.id == id,
                Complaint.deleted_at.is_(None),
                Complaint.room_id.in_(_room_ids(uid)),
            )
        ).unique().first()
        return to_owner_complaint_type(row) if row else None

    @strawberry.field(permission_classes=[IsOwner])
    def owner_complaint_messages(
        self,
        info: Info[GQLContext, None],
        complaint_id: int,
        after_id: int | None = None,
    ) -> list[MessageType]:
        """Pesan chat satu keluhan pada properti owner (hanya dibaca)."""
        db = info.context.db
        me = info.context.user

        owned = db.scalar(
            select(Complaint.id).where(
                Complaint.id == complaint_id,
                Complaint.deleted_at.is_(None),
                Complaint.room_id.in_(_room_ids(me.id)),
            )
        )
        if owned is None:  # bukan keluhan pada properti owner ini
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