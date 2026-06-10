from datetime import datetime
from pydantic import BaseModel, Field, ConfigDict
from typing import Optional


class RSVPResponse(BaseModel):
    response: str = Field(..., description="attending, not_attending, or maybe")
    guest_count: int = Field(default=1, ge=1)
    dietary_restrictions: Optional[str] = None
    special_requests: Optional[str] = None


class RSVPCreate(RSVPResponse):
    invitation_id: str


class RSVPUpdate(BaseModel):
    response: Optional[str] = None
    guest_count: Optional[int] = None
    dietary_restrictions: Optional[str] = None
    special_requests: Optional[str] = None


class RSVPData(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    
    rsvp_id: str
    invitation_id: str
    user_id: Optional[str]
    response: str
    guest_count: int
    dietary_restrictions: Optional[str]
    special_requests: Optional[str]
    responded_at: datetime
    created_at: datetime
    updated_at: datetime


class RSVPSummary(BaseModel):
    total_attending: int
    total_not_attending: int
    total_maybe: int
    total_pending: int
    total_guests: int


class RSVPFilters(BaseModel):
    response: Optional[str] = None
    skip: int = 0
    limit: int = 20
