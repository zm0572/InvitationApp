import uuid
from sqlalchemy import Boolean, Column, DateTime, String, Index
from app.db.base import Base

class OTP(Base):
    __tablename__ = "otps"
    __table_args__ = (
        Index('ix_otps_phone', 'phone'),
        Index('ix_otps_expires_at', 'expires_at'),
    )

    otp_id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    phone = Column(String(20), nullable=False)
    otp_code = Column(String(6), nullable=False)
    expires_at = Column(DateTime(timezone=True), nullable=False)
