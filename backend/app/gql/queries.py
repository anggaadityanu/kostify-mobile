import enum

import strawberry
from sqlalchemy import func, or_, select
from sqlalchemy.orm import contains_eager
from strawberry.types import Info

from ..models import Property, Room
from .context import GQLContext, IsAuthenticated
from .types import (
    RoomPage,
    RoomType,
    UserType,
    to_room_type,
)


@strawberry.enum
class RoomSort(enum.Enum):
    PRICE_ASC = "price_asc"
    PRICE_DESC = "price_desc"
    NEWEST = "newest"


@strawberry.input
class RoomFilter:
    search: str | None = None
    type: str | None = None  # kos_putra | kos_putri | kos_campur | kontrakan
    city: str | None = None
    price_min: int | None = None
    price_max: int | None = None


def _like(text: str) -> str:
    """Pola LIKE aman: karakter % dan _ dari pengguna dianggap teks biasa."""
    escaped = text.strip().replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
    return f"%{escaped}%"


def _available_rooms_stmt():
    """Dasar query: kamar tersedia milik properti yang belum dihapus (soft delete)."""
    return (
        select(Room)
        .join(Property, Property.id == Room.property_id)
        .options(contains_eager(Room.prop))
        .where(
            Room.status == "available",
            Room.deleted_at.is_(None),
            Property.deleted_at.is_(None),
        )
    )


@strawberry.type
class Query:
    @strawberry.field(permission_classes=[IsAuthenticated])
    def me(self, info: Info[GQLContext, None]) -> UserType:
        ctx = info.context
        return UserType(
            id=ctx.user.id,
            name=ctx.user.name,
            email=ctx.user.email,
            role=ctx.role,
        )

    @strawberry.field(permission_classes=[IsAuthenticated])
    def rooms(
        self,
        info: Info[GQLContext, None],
        filter: RoomFilter | None = None,
        sort: RoomSort = RoomSort.PRICE_ASC,
        limit: int = 9,
        offset: int = 0,
    ) -> RoomPage:
        db = info.context.db
        limit = max(1, min(limit, 50))  # batas aman: 1..50
        offset = max(0, offset)

        stmt = _available_rooms_stmt()
        if filter:
            if filter.search and filter.search.strip():
                like = _like(filter.search)
                stmt = stmt.where(
                    or_(
                        Property.name.like(like, escape="\\"),
                        Property.city.like(like, escape="\\"),
                        Property.address.like(like, escape="\\"),
                    )
                )
            if filter.type:
                stmt = stmt.where(Property.type == filter.type)
            if filter.city:
                stmt = stmt.where(Property.city == filter.city)
            if filter.price_min is not None:
                stmt = stmt.where(Room.price_monthly >= filter.price_min)
            if filter.price_max is not None:
                stmt = stmt.where(Room.price_monthly <= filter.price_max)

        total = db.scalar(select(func.count()).select_from(stmt.order_by(None).subquery())) or 0

        if sort == RoomSort.PRICE_DESC:
            stmt = stmt.order_by(Room.price_monthly.desc(), Room.id.desc())
        elif sort == RoomSort.NEWEST:
            stmt = stmt.order_by(Room.created_at.desc(), Room.id.desc())
        else:
            stmt = stmt.order_by(Room.price_monthly.asc(), Room.id.asc())

        rows = db.scalars(stmt.limit(limit).offset(offset)).unique().all()
        return RoomPage(
            items=[to_room_type(r) for r in rows],
            total=total,
            has_more=offset + len(rows) < total,
        )

    @strawberry.field(permission_classes=[IsAuthenticated])
    def room(self, info: Info[GQLContext, None], id: int) -> RoomType | None:
        db = info.context.db
        row = db.scalars(_available_rooms_stmt().where(Room.id == id)).unique().first()
        return to_room_type(row) if row else None

    @strawberry.field(permission_classes=[IsAuthenticated])
    def room_cities(self, info: Info[GQLContext, None]) -> list[str]:
        """Daftar kota untuk filter (dari properti aktif, seperti di web)."""
        db = info.context.db
        stmt = (
            select(Property.city)
            .where(
                Property.status == "active",
                Property.deleted_at.is_(None),
                Property.city.is_not(None),
            )
            .distinct()
            .order_by(Property.city)
        )
        return [c for c in db.scalars(stmt) if c]