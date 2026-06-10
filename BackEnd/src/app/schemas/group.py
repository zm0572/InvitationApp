from datetime import datetime
from pydantic import BaseModel, Field, ConfigDict
from typing import Optional, List


class GroupMemberCreate(BaseModel):
    name: str = Field(..., min_length=1, max_length=200)
    phone: str = Field(..., min_length=10, max_length=20)
    gender: Optional[str] = "all"  # male, female, all


class GroupMemberResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    member_id: str
    group_id: str
    name: str
    phone: str
    gender: str
    created_at: datetime


class GroupCreate(BaseModel):
    name: str = Field(..., min_length=1, max_length=100)
    description: Optional[str] = None
    members: Optional[List[GroupMemberCreate]] = []


class GroupUpdate(BaseModel):
    name: Optional[str] = None
    description: Optional[str] = None


class GroupResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    group_id: str
    owner_id: str
    name: str
    description: Optional[str] = None
    created_at: datetime
    updated_at: datetime
    members: List[GroupMemberResponse] = []
