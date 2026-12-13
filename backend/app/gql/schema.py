import strawberry
from strawberry.tools import merge_types

from .owner_queries import OwnerQuery
from .queries import Query as RoomQuery
from .tenant_queries import TenantQuery

Query = merge_types("Query", (RoomQuery, TenantQuery, OwnerQuery))

schema = strawberry.Schema(query=Query)