import strawberry

from ..config import settings
from ..models import Property, Room


def photo_url(path: str) -> str:
    base = settings.storage_base_url.rstrip("/")
    return f"{base}/{path.lstrip('/')}" if base else path


def _str_list(value) -> list[str]:
    """Kolom JSON bisa kosong/bukan list. Selalu kembalikan list teks."""
    if isinstance(value, list):
        return [str(v) for v in value]
    return []


@strawberry.type
class UserType:
    id: int
    name: str
    email: str
    role: str


@strawberry.type
class PropertyType:
    id: int
    name: str
    type: str  # kos_putra | kos_putri | kos_campur | kontrakan
    address: str
    city: str | None
    latitude: float | None
    longitude: float | None
    google_maps_url: str | None
    facilities: list[str]
    photos: list[str]


@strawberry.type
class RoomType:
    id: int
    room_number: str
    type: str  # standard | deluxe | vip
    description: str | None
    price_monthly: int
    price_yearly: int | None
    capacity: int
    size: float | None
    facilities: list[str]
    photos: list[str]
    cover_photo: str | None  # foto kamar, atau foto properti bila kamar tak punya
    status: str
    property: PropertyType


@strawberry.type
class RoomPage:
    items: list[RoomType]
    total: int
    has_more: bool


def to_property_type(p: Property) -> PropertyType:
    return PropertyType(
        id=p.id,
        name=p.name,
        type=p.type,
        address=p.address,
        city=p.city,
        latitude=float(p.latitude) if p.latitude is not None else None,
        longitude=float(p.longitude) if p.longitude is not None else None,
        google_maps_url=p.google_maps_url,
        facilities=_str_list(p.facilities),
        photos=[photo_url(x) for x in _str_list(p.photos)],
    )


def to_room_type(r: Room) -> RoomType:
    prop = to_property_type(r.prop)
    photos = [photo_url(x) for x in _str_list(r.photos)]
    cover = photos[0] if photos else (prop.photos[0] if prop.photos else None)
    return RoomType(
        id=r.id,
        room_number=r.room_number,
        type=r.type,
        description=r.description,
        price_monthly=int(r.price_monthly),
        price_yearly=int(r.price_yearly) if r.price_yearly is not None else None,
        capacity=r.capacity,
        size=float(r.size) if r.size is not None else None,
        facilities=_str_list(r.facilities),
        photos=photos,
        cover_photo=cover,
        status=r.status,
        property=prop,
    )