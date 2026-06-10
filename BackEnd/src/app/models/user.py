import uuid
from datetime import datetime, timezone
from sqlalchemy import Column, DateTime, String, Boolean, Index, func
from sqlalchemy.orm import relationship
from app.db.base import Base


class User(Base):
    __tablename__ = "users"
    __table_args__ = (
        Index('ix_users_email', 'email'),
        Index('ix_users_phone', 'phone'),
    )

    user_id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    name = Column(String(100), nullable=False)
    email = Column(String(150), unique=True, nullable=False)
    phone = Column(String(20), nullable=True)
    password_hash = Column(String(255), nullable=False)
    preferred_currency = Column(String(3), default="USD", nullable=False)  # ISO 4217 e.g. USD, INR, EUR

    is_verified = Column(Boolean, default=False)
    created_at = Column(
        DateTime(timezone=True), default=lambda: datetime.now(timezone.utc)
    )
    updated_at = Column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        onupdate=func.now()
    )

    events = relationship("Event", back_populates="host", cascade="all, delete-orphan")
