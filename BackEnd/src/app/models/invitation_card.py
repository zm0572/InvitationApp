import uuid
from datetime import datetime, timezone
from sqlalchemy import Column, DateTime, String, Boolean, Text, Integer, func
from sqlalchemy.orm import relationship
from app.db.base import Base

class InvitationCard(Base):
    """Invitation card templates (free and premium)"""
    __tablename__ = "invitation_cards"

    card_id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    name = Column(String(100), nullable=False)
    description = Column(Text, nullable=True)
    category = Column(String(50), nullable=False)  # wedding, birthday, corporate, etc.
    
    # Card type
    is_premium = Column(Boolean, default=False, nullable=False)
    price = Column(Integer, default=0, nullable=False)  # Price in cents (0 for free)
    
    # Design properties
    thumbnail_url = Column(String(500), nullable=True)
    preview_url = Column(String(500), nullable=True)
    background_color = Column(String(20), nullable=True)
    text_color = Column(String(20), nullable=True)
    font_family = Column(String(50), nullable=True)
    
    # Template structure (JSON string)
    template_structure = Column(Text, nullable=True)  # JSON with layout info
    
    # Metadata
    is_active = Column(Boolean, default=True, nullable=False)
    usage_count = Column(Integer, default=0, nullable=False)
    created_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updated_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=func.now())
    
    # Relationships
    events = relationship("Event", back_populates="invitation_card")
