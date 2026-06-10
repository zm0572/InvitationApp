from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from app.db.session import get_db
from app.core.dependencies import get_current_user
from app.services.message_service import MessageService
from app.schemas.message import MessageCreate, MessageResponse, ConversationPreview

router = APIRouter(prefix="/messages", tags=["messages"])


@router.post("", response_model=MessageResponse, status_code=status.HTTP_201_CREATED)
def send_message(
    message_data: MessageCreate,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Send a message in an invitation conversation"""
    try:
        message = MessageService.send_message(db, message_data, current_user)
        return MessageResponse.from_orm(message)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.get("/{message_id}", response_model=MessageResponse)
def get_message(
    message_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get a message by ID"""
    message = MessageService.get_message(db, message_id)
    if not message:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Message not found")
    return MessageResponse.from_orm(message)


@router.get("/invitation/{invitation_id}", response_model=list[MessageResponse])
def list_messages(
    invitation_id: str,
    skip: int = 0,
    limit: int = 50,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """List all messages in an invitation conversation"""
    messages = MessageService.list_messages(db, invitation_id, skip, limit)
    return [MessageResponse.from_orm(msg) for msg in messages]


@router.post("/{message_id}/delivered", response_model=MessageResponse)
def mark_as_delivered(
    message_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Mark message as delivered (WhatsApp double tick)"""
    try:
        message = MessageService.mark_as_delivered(db, message_id)
        return MessageResponse.from_orm(message)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.post("/{message_id}/read", response_model=MessageResponse)
def mark_as_read(
    message_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Mark message as read (WhatsApp blue tick)"""
    try:
        message = MessageService.mark_as_read(db, message_id)
        return MessageResponse.from_orm(message)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.post("/invitation/{invitation_id}/read-all")
def mark_conversation_as_read(
    invitation_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Mark all messages in a conversation as read"""
    count = MessageService.mark_conversation_as_read(db, invitation_id, current_user)
    return {"marked_as_read": count}


@router.put("/{message_id}", response_model=MessageResponse)
def edit_message(
    message_id: str,
    new_content: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Edit a message (only sender can edit)"""
    try:
        message = MessageService.edit_message(db, message_id, new_content, current_user)
        return MessageResponse.from_orm(message)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.delete("/{message_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_message(
    message_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Delete a message (only sender can delete)"""
    try:
        MessageService.delete_message(db, message_id, current_user)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.get("/invitation/{invitation_id}/unread-count")
def get_unread_count(
    invitation_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get count of unread messages"""
    count = MessageService.get_unread_count(db, invitation_id, current_user)
    return {"unread_count": count}


@router.get("/invitation/{invitation_id}/preview", response_model=ConversationPreview)
def get_conversation_preview(
    invitation_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get conversation preview (last message + unread count)"""
    preview = MessageService.get_conversation_preview(db, invitation_id)
    return preview
