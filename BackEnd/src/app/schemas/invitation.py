from datetime import datetime
from pydantic import BaseModel, Field, ConfigDict
from typing import Optional, List


class InvitationCreate(BaseModel):
    event_id: str
    recipient_name: Optional[str] = None
    recipient_email: Optional[str] = None
    recipient_phone: Optional[str] = None
    audience_type: Optional[str] = "all"   # all, men, ladies, children
    guest_count: Optional[int] = 1          # Number of guests for this invitee
    template_id: Optional[str] = None
    card_id: Optional[str] = None           # Premium card to use


class InvitationUpdate(BaseModel):
    recipient_name: Optional[str] = None
    recipient_email: Optional[str] = None
    recipient_phone: Optional[str] = None
    audience_type: Optional[str] = None
    guest_count: Optional[int] = None
    template_id: Optional[str] = None


class InvitationResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    invitation_id: str
    event_id: str
    sender_id: str
    recipient_name: Optional[str] = None
    recipient_email: Optional[str] = None
    recipient_phone: Optional[str] = None
    audience_type: str
    guest_count: int
    template_id: Optional[str] = None
    card_id: Optional[str] = None
    status: str
    billed_amount: int
    billed_currency: str
    is_billed: bool
    sent_at: Optional[datetime] = None
    opened_at: Optional[datetime] = None
    created_at: datetime
    updated_at: datetime


class BulkSendRequest(BaseModel):
    event_id: str
    recipients: List[dict] = Field(..., description="List of {name, email, phone, audience_type, guest_count} objects")
    template_id: Optional[str] = None
    card_id: Optional[str] = None


class BulkSendResult(BaseModel):
    sent_count: int
    failed_count: int
    total_billed: int
    currency: str
    results: List[dict]


class InvitationFilters(BaseModel):
    status: Optional[str] = None
    audience_type: Optional[str] = None
    skip: int = 0
    limit: int = 20
