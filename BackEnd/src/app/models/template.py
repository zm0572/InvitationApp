import uuid
import json
from datetime import datetime, timezone
from sqlalchemy import Column, DateTime, String, Text, ForeignKey, Boolean, func
from sqlalchemy.orm import relationship
from app.db.base import Base

class Template(Base):
    __tablename__ = "templates"

    template_id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    name = Column(String(100), nullable=False)
    description = Column(Text, nullable=True)
    content = Column(Text, nullable=False)
    is_premium = Column(Boolean, default=False)
    created_by = Column(String(36), ForeignKey("users.user_id"), nullable=False)
    created_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updated_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=func.now())

    author = relationship("User")
    invitations = relationship("Invitation", back_populates="template")

    def set_content(self, data: dict):
        self.content = json.dumps(data)

    def get_content(self) -> dict:
        return json.loads(self.content)
