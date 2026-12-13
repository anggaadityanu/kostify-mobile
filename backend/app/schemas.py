from pydantic import BaseModel, Field
from datetime import date, datetime


class LoginRequest(BaseModel):
    email: str = Field(min_length=3)
    password: str = Field(min_length=1)


class RegisterRequest(BaseModel):
    # Default kosong supaya validasi (dan pesan Indonesia-nya) kita tangani sendiri
    name: str = ""
    email: str = ""
    password: str = ""
    password_confirmation: str = ""


class RefreshRequest(BaseModel):
    refresh_token: str = Field(min_length=10)


class LogoutRequest(BaseModel):
    refresh_token: str = ""


class UserOut(BaseModel):
    id: int
    name: str
    email: str
    role: str  # tenant | owner


class TokenOut(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: int  # umur access token, dalam detik
    user: UserOut

class ProfileOut(BaseModel):
    id: int
    nik: str
    phone: str | None
    gender: str
    occupation: str | None
    address_origin: str | None
    emergency_contact_name: str | None
    emergency_contact_phone: str | None
    emergency_contact_relation: str | None
    ktp_url: str | None
    kk_url: str | None


class BookingCreate(BaseModel):
    room_id: int
    check_in_date: str = ""  # format YYYY-MM-DD
    duration_months: int | None = None
    notes: str | None = None


class BookingCreated(BaseModel):
    id: int
    booking_code: str
    status: str
    room_id: int
    check_in_date: date
    duration_months: int
    total_price: int
    message: str


class RenewalCreate(BaseModel):
    extra_months: int | None = None


class RenewalCreated(BaseModel):
    booking_id: int
    booking_code: str
    invoice_number: str
    extra_months: int
    new_duration_months: int
    new_check_out_date: date
    extra_amount: int
    total_price: int
    message: str


class ComplaintCreate(BaseModel):
    room_id: int
    category: str = ""
    priority: str = "medium"
    title: str = ""
    description: str = ""


class ComplaintCreated(BaseModel):
    id: int
    ticket_number: str
    status: str
    message: str


class MessageCreate(BaseModel):
    message: str = ""


class MessageOut(BaseModel):
    id: int
    complaint_id: int
    sender_name: str
    is_admin: bool
    is_mine: bool
    message: str
    created_at: datetime | None