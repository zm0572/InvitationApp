from pydantic import BaseModel
from datetime import datetime
from typing import Optional


class MessageCreate(BaseModel):
    invitation_id: str
    recipient_id: Optional[str] = None
    content: str
    message_type: Optional[str] = "text"


class MessageUpdate(BaseModel):
    content: str


class MessageResponse(BaseModel):
    message_id: str
    invitation_id: str
    sender_id: str
    recipient_id: Optional[str]
    content: str
    message_type: str
    status: str  # sent, delivered, read
    sent_at: datetime
    delivered_at: Optional[datetime]
    read_at: Optional[datetime]
    is_edited: bool
    edited_at: Optional[datetime]

    class Config:
        from_attributes = True


class ConversationPreview(BaseModel):
    last_message: Optional[dict]
    unread_count: int
