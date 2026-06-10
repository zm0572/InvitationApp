from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from app.db.session import get_db
from app.core.dependencies import get_current_user
from app.services.event_service import EventService
from app.schemas.event import EventCreate, EventUpdate, EventResponse, EventStats

router = APIRouter(prefix="/events", tags=["events"])


@router.post("", response_model=EventResponse, status_code=status.HTTP_201_CREATED)
def create_event(
    event_data: EventCreate,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Create a new event"""
    try:
        event = EventService.create_event(db, event_data, current_user)
        return EventResponse.model_validate(event)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))
    except Exception as e:
        error_str = str(e)
        print(f"Unexpected error in create_event: {error_str}")
        import traceback
        traceback.print_exc()
        # Return a user-friendly message for FK violations
        if 'ForeignKeyViolation' in error_str or 'foreign key' in error_str.lower():
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid card_id: the selected invitation card does not exist"
            )
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Failed to create event: {error_str}"
        )


@router.get("/{event_id}", response_model=EventResponse)
def get_event(
    event_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get event details"""
    try:
        event = EventService.get_event(db, event_id)
        if not event:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Event not found")
        return EventResponse.model_validate(event)
    except HTTPException:
        raise
    except Exception as e:
        print(f"Error fetching event {event_id}: {str(e)}")
        import traceback
        traceback.print_exc()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Failed to fetch event: {str(e)}"
        )


@router.get("", response_model=list[EventResponse])
def list_events(
    skip: int = 0,
    limit: int = 20,
    status: str = None,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """List events for current user"""
    events = EventService.list_events(db, current_user, skip, limit, status)
    return [EventResponse.model_validate(event) for event in events]


@router.put("/{event_id}", response_model=EventResponse)
def update_event(
    event_id: str,
    event_data: EventUpdate,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Update an event (host only)"""
    try:
        event = EventService.update_event(db, event_id, current_user, event_data)
        return EventResponse.model_validate(event)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.delete("/{event_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_event(
    event_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Delete an event (host only)"""
    try:
        EventService.delete_event(db, event_id, current_user)
    except PermissionError as e:
        print(f"Delete unauthorized: {str(e)}")
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="You are not the host of this event")
    except ValueError as e:
        print(f"Delete failed: {str(e)}")
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(e))
    except Exception as e:
        print(f"Unexpected delete error for event {event_id}: {str(e)}")
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR, detail=str(e))


@router.get("/{event_id}/stats", response_model=EventStats)
def get_event_stats(
    event_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get event statistics"""
    event = EventService.get_event(db, event_id)
    if not event:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Event not found")
    
    stats = EventService.get_event_stats(db, event_id)
    return stats


@router.get("/{event_id}/sub-events", response_model=list[EventResponse])
def get_sub_events(
    event_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get all sub-events for a parent event"""
    try:
        sub_events = EventService.get_sub_events(db, event_id)
        return [EventResponse.model_validate(event) for event in sub_events]
    except Exception as e:
        print(f"Error fetching sub-events for {event_id}: {str(e)}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Failed to fetch sub-events: {str(e)}"
        )

