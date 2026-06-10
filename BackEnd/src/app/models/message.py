import uuid
from datetime import datetime, timezone
from sqlalchemy import Column, DateTime, String, ForeignKey, Boolean, Index, func
from sqlalchemy.orm import relationship
from app.db.base import Base


class Message(Base):
    __tablename__ = "messages"
    __table_args__ = (
        Index('ix_messages_invitation_id', 'invitation_id'),
        Index('ix_messages_sender_id', 'sender_id'),
        Index('ix_messages_status', 'status'),
        Index('ix_messages_sent_at', 'sent_at'),
    )

    message_id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    invitation_id = Column(String(36), ForeignKey("invitations.invitation_id", ondelete="CASCADE"), nullable=False)
    sender_id = Column(String(36), ForeignKey("users.user_id"), nullable=False)
    recipient_id = Column(String(36), ForeignKey("users.user_id"), nullable=True)
    
    content = Column(String(1000), nullable=False)
    message_type = Column(String(20), default="text", nullable=False)  # text, image, document, etc.
    
    # WhatsApp-style status tracking
    status = Column(String(20), default="sent", nullable=False)  # sent, delivered, read
    sent_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    delivered_at = Column(DateTime(timezone=True), nullable=True)
    read_at = Column(DateTime(timezone=True), nullable=True)
    
    is_edited = Column(Boolean, default=False)
    edited_at = Column(DateTime(timezone=True), nullable=True)
    
    created_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updated_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=func.now())

    invitation = relationship("Invitation", back_populates="messages")
    sender = relationship("User", foreign_keys=[sender_id])
    recipient = relationship("User", foreign_keys=[recipient_id])
