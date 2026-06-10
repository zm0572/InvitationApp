import uuid
from datetime import datetime, timezone
from sqlalchemy import Column, DateTime, String, Text, ForeignKey, Index, func
from sqlalchemy.orm import relationship
from app.db.base import Base
import app.models.basemodel as basemodel


class Event(Base, basemodel.BaseModel):
    __tablename__ = "events"
    __table_args__ = (
        Index('ix_events_host_id', 'host_id'),
        Index('ix_events_parent_event_id', 'parent_event_id'),
        Index('ix_events_status', 'status'),
        Index('ix_events_event_date', 'event_date'),
    )

    event_id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    host_id = Column(String(36), ForeignKey("users.user_id", ondelete="CASCADE"), nullable=False)
    parent_event_id = Column(String(36), ForeignKey("events.event_id", ondelete="CASCADE"), nullable=True)
    title = Column(String(200), nullable=False)
    description = Column(Text, nullable=True)
    location = Column(String(255), nullable=True)
    event_date = Column(DateTime(timezone=True), nullable=True)  # Null for main events
    event_type = Column(String(50), nullable=True)
    status = Column(String(20), default="draft", nullable=False)
    card_id = Column(String(36), ForeignKey("invitation_cards.card_id"), nullable=True)
    created_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updated_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=func.now())

    host = relationship("User", back_populates="events")
    parent_event = relationship(
        "Event",
        remote_side=[event_id],
        back_populates="sub_events",
        foreign_keys=[parent_event_id],
    )
    sub_events = relationship(
        "Event",
        back_populates="parent_event",
        foreign_keys="Event.parent_event_id",
    )
    invitations = relationship("Invitation", back_populates="event", cascade="all, delete-orphan")
    reminders = relationship("Reminder", back_populates="event", cascade="all, delete-orphan")
    invitation_card = relationship("InvitationCard", back_populates="events")