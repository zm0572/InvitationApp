from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel
from sqlalchemy.orm import Session
from app.db.session import get_db
from app.core.dependencies import get_current_user
from app.services.invitation_service import InvitationService
from app.schemas.invitation import (
    InvitationCreate,
    InvitationResponse,
    BulkSendRequest,
    BulkSendResult
)

router = APIRouter(prefix="/invitations", tags=["invitations"])


class StatusUpdate(BaseModel):
    status: str


@router.post("", response_model=InvitationResponse, status_code=status.HTTP_201_CREATED)
def create_invitation(
    invitation_data: InvitationCreate,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Create a new invitation"""
    try:
        invitation = InvitationService.create_invitation(db, invitation_data, current_user)
        return InvitationResponse.from_orm(invitation)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.post("/bulk-send", response_model=BulkSendResult)
def bulk_send_invitations(
    bulk_data: BulkSendRequest,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Send multiple invitations in bulk"""
    try:
        result = InvitationService.bulk_send_invitations(db, bulk_data, current_user)
        return result
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.get("/{invitation_id}", response_model=InvitationResponse)
def get_invitation(
    invitation_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get invitation details"""
    invitation = InvitationService.get_invitation(db, invitation_id)
    if not invitation:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Invitation not found")
    return InvitationResponse.from_orm(invitation)


@router.get("/event/{event_id}", response_model=list[InvitationResponse])
def list_invitations(
    event_id: str,
    skip: int = 0,
    limit: int = 100,
    status: str = None,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """List invitations for an event"""
    invitations = InvitationService.list_invitations(db, event_id, skip, limit, status)
    return [InvitationResponse.from_orm(inv) for inv in invitations]


@router.patch("/{invitation_id}/status", response_model=InvitationResponse)
def update_invitation_status(
    invitation_id: str,
    body: StatusUpdate,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Update invitation status (pending → sent → opened)"""
    valid = ["pending", "sent", "opened", "bounced", "failed"]
    if body.status not in valid:
        raise HTTPException(status_code=400, detail=f"Invalid status. Must be one of: {valid}")
    try:
        invitation = InvitationService.update_invitation_status(db, invitation_id, body.status)
        return InvitationResponse.from_orm(invitation)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.put("/{invitation_id}/resend", response_model=InvitationResponse)
def resend_invitation(
    invitation_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Resend an invitation"""
    try:
        InvitationService.resend_invitation(db, invitation_id)
        invitation = InvitationService.get_invitation(db, invitation_id)
        return InvitationResponse.from_orm(invitation)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.delete("/{invitation_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_invitation(
    invitation_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Delete an invitation"""
    try:
        InvitationService.delete_invitation(db, invitation_id)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))
