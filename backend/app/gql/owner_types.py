import dataclasses

import strawberry

from ..models import Booking, Complaint, Payment, Property, Room
from .tenant_types import (
    BookingType,
    ComplaintType,
    PaymentType,
    to_booking_type,
    to_complaint_type,
    to_payment_type,
)


def _tenant_name(obj) -> str:
    tenant = getattr(obj, "tenant", None)
    return tenant.user.name if tenant is not None and tenant.user else "-"


@strawberry.type
class OwnerRoomType:
    id: int
    room_number: str
    type: str  # standard | deluxe | vip
    price_monthly: int
    status: str  # available | booked | occupied | maintenance


@strawberry.type
class OwnerPropertyType:
    id: int
    name: str
    type: str  # kos_putra | kos_putri | kos_campur | kontrakan
    address: str
    city: str | None
    status: str  # active | inactive
    rooms_count: int
    available_count: int
    rooms: list[OwnerRoomType]


@strawberry.type
class MonthStatType:
    label: str  # Jun, Jul, ...
    year: int
    month: int
    revenue: int
    bookings: int


@strawberry.type
class OwnerBookingType(BookingType):
    tenant_name: str


@strawberry.type
class OwnerBookingPage:
    items: list[OwnerBookingType]
    total: int
    has_more: bool


@strawberry.type
class OwnerPaymentType(PaymentType):
    tenant_name: str


@strawberry.type
class OwnerPaymentPage:
    items: list[OwnerPaymentType]
    total: int
    has_more: bool
    paid_count: int
    waiting_count: int  # unpaid + pending
    overdue_count: int
    monthly_revenue: int


@strawberry.type
class OwnerComplaintType(ComplaintType):
    tenant_name: str


@strawberry.type
class OwnerDashboard:
    total_properties: int
    total_rooms: int
    available_rooms: int
    occupied_rooms: int
    booked_rooms: int
    maintenance_rooms: int
    occupancy_rate: float
    total_tenants: int
    pending_bookings: int
    monthly_revenue: int
    overdue_count: int
    revenue_by_month: list[MonthStatType]
    overdue_payments: list[OwnerPaymentType]


def to_owner_property_type(p: Property) -> OwnerPropertyType:
    rooms = sorted(p.rooms, key=lambda r: r.room_number)
    return OwnerPropertyType(
        id=p.id,
        name=p.name,
        type=p.type,
        address=p.address,
        city=p.city,
        status=p.status,
        rooms_count=len(rooms),
        available_count=sum(1 for r in rooms if r.status == "available"),
        rooms=[
            OwnerRoomType(
                id=r.id,
                room_number=r.room_number,
                type=r.type,
                price_monthly=int(r.price_monthly),
                status=r.status,
            )
            for r in rooms
        ],
    )


def to_owner_booking_type(b: Booking) -> OwnerBookingType:
    base = dataclasses.asdict(to_booking_type(b))
    return OwnerBookingType(**base, tenant_name=_tenant_name(b))


def to_owner_payment_type(p: Payment) -> OwnerPaymentType:
    base = dataclasses.asdict(to_payment_type(p))
    return OwnerPaymentType(**base, tenant_name=_tenant_name(p.booking))


def to_owner_complaint_type(c: Complaint) -> OwnerComplaintType:
    base = dataclasses.asdict(to_complaint_type(c))
    return OwnerComplaintType(**base, tenant_name=_tenant_name(c))