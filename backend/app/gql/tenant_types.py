import datetime as dt

import strawberry

from ..models import Booking, Complaint, ComplaintMessage, Payment, Tenant
from ..storage import public_url


@strawberry.type
class BookingType:
    id: int
    booking_code: str
    room_id: int
    room_number: str
    property_name: str
    property_address: str
    property_city: str | None
    owner_name: str | None
    check_in_date: dt.date
    check_out_date: dt.date | None
    duration_months: int
    price_per_month: int
    total_price: int
    status: str  # pending | approved | active | completed | cancelled
    notes: str | None


@strawberry.type
class PaymentType:
    id: int
    invoice_number: str
    booking_code: str
    property_name: str
    room_number: str
    amount: int
    fine_amount: int
    total_amount: int
    due_date: dt.date
    paid_date: dt.date | None
    status: str  # unpaid | pending | paid | overdue | cancelled
    is_renewal: bool
    period_month: int | None


@strawberry.type
class PaymentPage:
    items: list[PaymentType]
    total: int
    has_more: bool
    unpaid_count: int
    pending_count: int
    paid_count: int


@strawberry.type
class ComplaintType:
    id: int
    ticket_number: str
    title: str
    description: str
    category: str
    priority: str
    status: str  # open | in_progress | resolved | closed
    is_locked: bool
    room_id: int
    room_number: str
    property_name: str
    created_at: dt.datetime | None


@strawberry.type
class MessageType:
    id: int
    complaint_id: int
    sender_name: str
    is_admin: bool
    is_mine: bool
    message: str
    created_at: dt.datetime | None


@strawberry.type
class TenantDashboard:
    profile_complete: bool
    has_overdue: bool
    contact_phone: str | None
    active_booking: BookingType | None
    pending_bookings: list[BookingType]
    current_payment: PaymentType | None
    last_paid_payment: PaymentType | None
    latest_payments: list[PaymentType]
    open_complaints: list[ComplaintType]
    open_complaint_count: int


def to_booking_type(b: Booking) -> BookingType:
    room = b.room
    prop = room.prop
    return BookingType(
        id=b.id,
        booking_code=b.booking_code,
        room_id=room.id,
        room_number=room.room_number,
        property_name=prop.name,
        property_address=prop.address,
        property_city=prop.city,
        owner_name=prop.owner.name if prop.owner else None,
        check_in_date=b.check_in_date,
        check_out_date=b.check_out_date,
        duration_months=b.duration_months,
        price_per_month=int(b.total_price / b.duration_months) if b.duration_months else 0,
        total_price=int(b.total_price),
        status=b.status,
        notes=b.notes,
    )


def to_payment_type(p: Payment) -> PaymentType:
    booking = p.booking
    room = booking.room
    return PaymentType(
        id=p.id,
        invoice_number=p.invoice_number,
        booking_code=booking.booking_code,
        property_name=room.prop.name,
        room_number=room.room_number,
        amount=int(p.amount),
        fine_amount=int(p.fine_amount),
        total_amount=int(p.total_amount),
        due_date=p.due_date,
        paid_date=p.paid_date,
        status=p.status,
        is_renewal=bool(p.is_renewal),
        period_month=p.period_month,
    )


def to_complaint_type(c: Complaint) -> ComplaintType:
    return ComplaintType(
        id=c.id,
        ticket_number=c.ticket_number,
        title=c.title,
        description=c.description,
        category=c.category,
        priority=c.priority,
        status=c.status,
        is_locked=c.status in ("resolved", "closed"),
        room_id=c.room.id,
        room_number=c.room.room_number,
        property_name=c.room.prop.name,
        created_at=c.created_at,
    )


def to_message_type(
    m: ComplaintMessage, *, is_admin: bool, is_mine: bool
) -> MessageType:
    return MessageType(
        id=m.id,
        complaint_id=m.complaint_id,
        sender_name=m.sender.name,
        is_admin=is_admin,
        is_mine=is_mine,
        message=m.message,
        created_at=m.created_at,
    )


@strawberry.type
class ProfileType:
    id: int
    nik: str
    phone: str | None
    gender: str  # male | female
    occupation: str | None
    address_origin: str | None
    emergency_contact_name: str | None
    emergency_contact_phone: str | None
    emergency_contact_relation: str | None
    ktp_url: str | None
    kk_url: str | None


def to_profile_type(t: Tenant) -> ProfileType:
    return ProfileType(
        id=t.id,
        nik=t.nik,
        phone=t.phone,
        gender=t.gender,
        occupation=t.occupation,
        address_origin=t.address_origin,
        emergency_contact_name=t.emergency_contact_name,
        emergency_contact_phone=t.emergency_contact_phone,
        emergency_contact_relation=t.emergency_contact_relation,
        ktp_url=public_url(t.ktp_file),
        kk_url=public_url(t.kk_file),
    )

@strawberry.type
class NotificationType:
    id: str
    title: str
    message: str
    url: str | None
    read: bool
    created_at: dt.datetime | None