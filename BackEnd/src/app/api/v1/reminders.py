from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from app.db.session import get_db
from app.core.dependencies import get_current_user
from app.services.reminder_service import ReminderService
from app.schemas.reminder import ReminderCreate, ReminderUpdate, ReminderResponse, ReminderResult

router = APIRouter(prefix="/reminders", tags=["reminders"])


@router.post("", response_model=ReminderResponse, status_code=status.HTTP_201_CREATED)
def schedule_reminder(
    reminder_data: ReminderCreate,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Schedule a reminder for an event"""
    try:
        reminder = ReminderService.schedule_reminder(db, reminder_data)
        return ReminderResponse.from_orm(reminder)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.get("/{reminder_id}", response_model=ReminderResponse)
def get_reminder(
    reminder_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get reminder details"""
    reminder = ReminderService.get_reminder(db, reminder_id)
    if not reminder:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Reminder not found")
    return ReminderResponse.from_orm(reminder)


@router.get("/event/{event_id}", response_model=list[ReminderResponse])
def list_reminders(
    event_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """List reminders for an event"""
    reminders = ReminderService.list_reminders(db, event_id)
    return [ReminderResponse.from_orm(r) for r in reminders]


@router.put("/{reminder_id}", response_model=ReminderResponse)
def update_reminder(
    reminder_id: str,
    reminder_data: ReminderUpdate,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Update a reminder"""
    try:
        reminder = ReminderService.update_reminder(db, reminder_id, reminder_data)
        return ReminderResponse.from_orm(reminder)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.delete("/{reminder_id}", status_code=status.HTTP_204_NO_CONTENT)
def cancel_reminder(
    reminder_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Cancel a reminder"""
    try:
        ReminderService.cancel_reminder(db, reminder_id)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.post("/{reminder_id}/send", response_model=ReminderResult)
def send_reminder(
    reminder_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Send a specific reminder"""
    try:
        reminder = ReminderService.get_reminder(db, reminder_id)
        if not reminder:
            raise ValueError("Reminder not found")
        
        result = ReminderService.send_reminders(db, reminder.event_id)
        return result
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))
