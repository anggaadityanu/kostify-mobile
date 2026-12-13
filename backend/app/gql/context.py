from fastapi import Depends
from sqlalchemy.orm import Session
from strawberry.fastapi import BaseContext
from strawberry.permission import BasePermission
from strawberry.types import Info

from ..database import get_db
from ..deps import get_optional_user, pick_role
from ..models import User, get_role_names


class GQLContext(BaseContext):
    def __init__(self, db: Session, user: User | None, role: str | None):
        super().__init__()
        self.db = db
        self.user = user
        self.role = role


def get_context(
    db: Session = Depends(get_db),
    user: User | None = Depends(get_optional_user),
) -> GQLContext:
    role = pick_role(get_role_names(db, user.id)) if user else None
    return GQLContext(db=db, user=user, role=role)


class IsAuthenticated(BasePermission):
    message = "Anda harus login terlebih dahulu."

    def has_permission(self, source, info: Info, **kwargs) -> bool:
        ctx = info.context
        return ctx.user is not None and ctx.role is not None


class IsTenant(BasePermission):
    message = "Fitur ini hanya untuk penyewa."

    def has_permission(self, source, info: Info, **kwargs) -> bool:
        ctx = info.context
        return ctx.user is not None and ctx.role == "tenant"

class IsOwner(BasePermission):
    message = "Fitur ini hanya untuk pemilik usaha."

    def has_permission(self, source, info: Info, **kwargs) -> bool:
        ctx = info.context
        return ctx.user is not None and ctx.role == "owner"