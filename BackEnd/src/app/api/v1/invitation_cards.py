from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from app.db.session import get_db
from app.core.dependencies import get_current_user
from app.models.invitation_card import InvitationCard
from typing import List, Optional
from pydantic import BaseModel

router = APIRouter(prefix="/invitation-cards", tags=["invitation-cards"])


class InvitationCardResponse(BaseModel):
    card_id: str
    name: str
    description: Optional[str]
    category: str
    is_premium: bool
    price: int
    thumbnail_url: Optional[str]
    preview_url: Optional[str]
    background_color: Optional[str]
    text_color: Optional[str]
    font_family: Optional[str]
    template_structure: Optional[str]
    usage_count: int
    
    class Config:
        from_attributes = True


@router.get("", response_model=List[InvitationCardResponse])
def list_invitation_cards(
    category: Optional[str] = None,
    is_premium: Optional[bool] = None,
    skip: int = 0,
    limit: int = 50,
    db: Session = Depends(get_db)
):
    """List all invitation cards (free and premium)"""
    query = db.query(InvitationCard).filter(InvitationCard.is_active == True)
    
    if category:
        query = query.filter(InvitationCard.category == category)
    
    if is_premium is not None:
        query = query.filter(InvitationCard.is_premium == is_premium)
    
    cards = query.offset(skip).limit(limit).all()
    return cards


@router.get("/{card_id}", response_model=InvitationCardResponse)
def get_invitation_card(
    card_id: str,
    db: Session = Depends(get_db)
):
    """Get a specific invitation card"""
    card = db.query(InvitationCard).filter(InvitationCard.card_id == card_id).first()
    
    if not card:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Card not found")
    
    return card


@router.get("/categories/list", response_model=List[str])
def list_categories(db: Session = Depends(get_db)):
    """Get all available card categories"""
    categories = db.query(InvitationCard.category).distinct().all()
    return [cat[0] for cat in categories]
