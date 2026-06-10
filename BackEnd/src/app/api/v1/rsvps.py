from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from app.db.session import get_db
from app.core.dependencies import get_current_user
from app.services.rsvp_service import RSVPService
from app.schemas.rsvp import RSVPResponse, RSVPData, RSVPSummary

router = APIRouter(prefix="/rsvps", tags=["rsvps"])


@router.post("", response_model=RSVPData, status_code=status.HTTP_201_CREATED)
def submit_rsvp(
    invitation_id: str,
    response_data: RSVPResponse,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Submit an RSVP response"""
    try:
        rsvp = RSVPService.submit_rsvp(db, invitation_id, response_data, current_user)
        return RSVPData.from_orm(rsvp)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.get("/{invitation_id}", response_model=RSVPData)
def get_rsvp(
    invitation_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get RSVP for an invitation"""
    rsvp = RSVPService.get_rsvp(db, invitation_id)
    if not rsvp:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="RSVP not found")
    return RSVPData.from_orm(rsvp)


@router.put("/{invitation_id}", response_model=RSVPData)
def update_rsvp(
    invitation_id: str,
    response_data: RSVPResponse,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Update an RSVP response"""
    try:
        rsvp = RSVPService.update_rsvp(db, invitation_id, response_data)
        return RSVPData.from_orm(rsvp)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.get("/event/{event_id}/summary", response_model=RSVPSummary)
def get_rsvp_summary(
    event_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get RSVP summary for an event"""
    summary = RSVPService.get_rsvp_summary(db, event_id)
    return summary


@router.get("/event/{event_id}", response_model=list[RSVPData])
def list_rsvps(
    event_id: str,
    skip: int = 0,
    limit: int = 20,
    response: str = None,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """List RSVPs for an event"""
    rsvps = RSVPService.list_rsvps(db, event_id, skip, limit, response)
    return [RSVPData.from_orm(rsvp) for rsvp in rsvps]
