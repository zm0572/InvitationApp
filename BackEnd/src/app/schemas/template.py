from datetime import datetime
from pydantic import BaseModel, Field, ConfigDict
from typing import Optional, Dict, Any


class TemplateCreate(BaseModel):
    name: str = Field(..., min_length=1, max_length=100)
    description: Optional[str] = None
    content: Dict[str, Any]
    is_premium: bool = False


class TemplateUpdate(BaseModel):
    name: Optional[str] = None
    description: Optional[str] = None
    content: Optional[Dict[str, Any]] = None


class TemplateResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    
    template_id: str
    name: str
    description: Optional[str]
    content: Dict[str, Any]
    is_premium: bool
    created_by: str
    created_at: datetime
    updated_at: datetime
