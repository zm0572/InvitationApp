import uuid
from datetime import datetime, timezone
from sqlalchemy import Column, DateTime, String, ForeignKey, Integer, Text, Index, func
from sqlalchemy.orm import relationship
from app.db.base import Base

class RSVP(Base):
    __tablename__ = "rsvps"
    __table_args__ = (
        Index('ix_rsvps_invitation_id', 'invitation_id'),
        Index('ix_rsvps_user_id', 'user_id'),
        Index('ix_rsvps_response', 'response'),
    )

    rsvp_id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    invitation_id = Column(String(36), ForeignKey("invitations.invitation_id", ondelete="CASCADE"), nullable=False, unique=True)
    user_id = Column(String(36), ForeignKey("users.user_id"), nullable=True)

    response = Column(String(20), nullable=False)
    guest_count = Column(Integer, default=1, nullable=False)
    dietary_restrictions = Column(Text, nullable=True)
    special_requests = Column(Text, nullable=True)
    responded_at = Column(DateTime(timezone=True), nullable=False, default=lambda: datetime.now(timezone.utc))
    created_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updated_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=func.now())

    invitation = relationship("Invitation", back_populates="rsvp")
    user = relationship("User")
