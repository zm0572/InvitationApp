from datetime import datetime
from pydantic import BaseModel, Field, ConfigDict
from typing import Optional


class EventCreate(BaseModel):
    title: str = Field(..., min_length=1, max_length=200)
    description: Optional[str] = None
    location: Optional[str] = None
    event_date: Optional[datetime] = None   # Optional — sub-events carry the date
    event_type: Optional[str] = None
    card_id: Optional[str] = None
    parent_event_id: Optional[str] = None   # Set when creating a sub-event


class EventUpdate(BaseModel):
    title: Optional[str] = None
    description: Optional[str] = None
    location: Optional[str] = None
    event_date: Optional[datetime] = None
    status: Optional[str] = None
    card_id: Optional[str] = None
    parent_event_id: Optional[str] = None


class EventResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    event_id: str
    host_id: str
    parent_event_id: Optional[str] = None
    title: str
    description: Optional[str] = None
    location: Optional[str] = None
    event_date: Optional[datetime] = None
    event_type: Optional[str] = None
    status: str
    card_id: Optional[str] = None
    created_at: datetime
    updated_at: datetime


class EventStats(BaseModel):
    total_invitations: int
    rsvp_attending: int
    rsvp_not_attending: int
    rsvp_maybe: int
    rsvp_pending: int
