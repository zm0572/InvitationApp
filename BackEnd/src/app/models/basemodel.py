from datetime import datetime, timezone
from sqlalchemy import Column, DateTime, Boolean, func, String

class BaseModel:
    created_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updated_at = Column(DateTime(timezone=True), nullable=True, server_default=func.now(), onupdate=func.now())
