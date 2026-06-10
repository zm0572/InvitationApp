import uuid
from datetime import datetime, timezone
from sqlalchemy import Column, DateTime, String, ForeignKey, Integer, Boolean, Index, func
from sqlalchemy.orm import relationship
from app.db.base import Base

class Invitation(Base):
    __tablename__ = "invitations"
    __table_args__ = (
        Index('ix_invitations_event_id', 'event_id'),
        Index('ix_invitations_sender_id', 'sender_id'),
        Index('ix_invitations_status', 'status'),
        Index('ix_invitations_audience_type', 'audience_type'),
    )

    invitation_id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    event_id = Column(String(36), ForeignKey("events.event_id", ondelete="CASCADE"), nullable=False)
    sender_id = Column(String(36), ForeignKey("users.user_id"), nullable=False)

    recipient_name = Column(String(200), nullable=True)
    recipient_email = Column(String(150), nullable=True)
    recipient_phone = Column(String(20), nullable=True)
    audience_type = Column(String(20), default="all", nullable=False)  # all, men, ladies, children
    guest_count = Column(Integer, default=1, nullable=False)  # Number of guests for this invitee

    template_id = Column(String(36), ForeignKey("templates.template_id"), nullable=True)
    status = Column(String(20), default="pending", nullable=False)
    sent_at = Column(DateTime(timezone=True), nullable=True)
    opened_at = Column(DateTime(timezone=True), nullable=True)

    # Billing fields for premium card
    card_id = Column(String(36), ForeignKey("invitation_cards.card_id"), nullable=True)
    billed_amount = Column(Integer, default=0, nullable=False)   # Amount charged in cents
    billed_currency = Column(String(3), default="USD", nullable=False)
    is_billed = Column(Boolean, default=False, nullable=False)   # True once charged

    created_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updated_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=func.now())

    event = relationship("Event", back_populates="invitations")
    sender = relationship("User", foreign_keys=[sender_id])
    template = relationship("Template", back_populates="invitations")
    rsvp = relationship("RSVP", back_populates="invitation", uselist=False, cascade="all, delete-orphan")
    messages = relationship("Message", back_populates="invitation", cascade="all, delete-orphan")
