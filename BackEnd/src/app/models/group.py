import uuid
from datetime import datetime, timezone
from sqlalchemy import Column, DateTime, String, ForeignKey, Integer, Boolean, Index, func
from sqlalchemy.orm import relationship
from app.db.base import Base


class InviteeGroup(Base):
    """A named group of invitees (e.g. Family, Friends, Office)"""
    __tablename__ = "invitee_groups"
    __table_args__ = (
        Index('ix_invitee_groups_owner_id', 'owner_id'),
    )

    group_id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    owner_id = Column(String(36), ForeignKey("users.user_id", ondelete="CASCADE"), nullable=False)
    name = Column(String(100), nullable=False)          # e.g. "Family", "Office"
    description = Column(String(255), nullable=True)
    created_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updated_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=func.now())

    members = relationship("GroupMember", back_populates="group", cascade="all, delete-orphan")
    owner = relationship("User")


class GroupMember(Base):
    """A member within an invitee group"""
    __tablename__ = "group_members"
    __table_args__ = (
        Index('ix_group_members_group_id', 'group_id'),
    )

    member_id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    group_id = Column(String(36), ForeignKey("invitee_groups.group_id", ondelete="CASCADE"), nullable=False)
    name = Column(String(200), nullable=False)
    phone = Column(String(20), nullable=False)
    gender = Column(String(10), default="all", nullable=False)  # male, female, all
    created_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))

    group = relationship("InviteeGroup", back_populates="members")
