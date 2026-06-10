from datetime import datetime
from pydantic import BaseModel, Field, ConfigDict
from typing import Optional


class ReminderCreate(BaseModel):
    event_id: str
    reminder_type: str = Field(..., description="email or sms")
    send_before_days: int = Field(..., ge=1)
    message: Optional[str] = None


class ReminderUpdate(BaseModel):
    send_before_days: Optional[int] = None
    message: Optional[str] = None


class ReminderResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    
    reminder_id: str
    event_id: str
    reminder_type: str
    send_before_days: int
    message: Optional[str]
    status: str
    scheduled_at: datetime
    sent_at: Optional[datetime]
    created_at: datetime


class ReminderResult(BaseModel):
    sent_count: int
    failed_count: int
