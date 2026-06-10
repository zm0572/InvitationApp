from datetime import datetime, timezone
from sqlalchemy.orm import Session
from sqlalchemy import and_
from app.models.event import Event
from app.models.invitation import Invitation
from app.models.rsvp import RSVP
from app.schemas.event import EventCreate, EventUpdate, EventStats


class EventService:
    @staticmethod
    def create_event(db: Session, event_data: EventCreate, host_id: str) -> Event:
        """Create a new event"""
        try:
            # Validate card_id if provided
            if event_data.card_id:
                from app.models.invitation_card import InvitationCard
                card = db.query(InvitationCard).filter(
                    InvitationCard.card_id == event_data.card_id
                ).first()
                if not card:
                    raise ValueError("Invitation card not found.")

            # Validate parent_event_id if provided (creating a sub-event directly)
            if event_data.parent_event_id:
                parent = db.query(Event).filter(
                    Event.event_id == event_data.parent_event_id
                ).first()
                if not parent:
                    raise ValueError("Parent event not found")
                if parent.host_id != host_id:
                    raise ValueError("Cannot create sub-event for another user's event")

            # Normalize event_date
            event_date = event_data.event_date
            if event_date is not None:
                if isinstance(event_date, str):
                    event_date = datetime.fromisoformat(event_date.replace('Z', '+00:00'))
                if event_date.tzinfo is None:
                    event_date = event_date.replace(tzinfo=timezone.utc)

            event = Event(
                host_id=host_id,
                parent_event_id=event_data.parent_event_id,
                title=event_data.title,
                description=event_data.description,
                location=event_data.location,
                event_date=event_date,
                event_type=event_data.event_type or "general",
                card_id=event_data.card_id,
                status="draft",
            )
            db.add(event)
            db.commit()
            db.refresh(event)
            return event
        except Exception as e:
            db.rollback()
            print(f"Error creating event: {str(e)}")
            raise
    @staticmethod
    def get_event(db: Session, event_id: str) -> Event:
        """Get event by ID"""
        return db.query(Event).filter(Event.event_id == event_id).first()

    @staticmethod
    def list_events(db: Session, host_id: str, skip: int = 0, limit: int = 100, status: str = None) -> list:
        """List ALL events for a host (both main and sub-events) so frontend can group them"""
        query = db.query(Event).filter(Event.host_id == host_id)
        if status:
            query = query.filter(Event.status == status)
        return query.order_by(Event.created_at.asc()).offset(skip).limit(limit).all()

    @staticmethod
    def get_sub_events(db: Session, parent_event_id: str) -> list:
        """Get all sub-events for a parent event"""
        return db.query(Event).filter(Event.parent_event_id == parent_event_id).all()

    @staticmethod
    def update_event(db: Session, event_id: str, host_id: str, event_data: EventUpdate) -> Event:
        """Update an event (host only)"""
        event = db.query(Event).filter(
            and_(Event.event_id == event_id, Event.host_id == host_id)
        ).first()
        
        if not event:
            raise ValueError("Event not found or unauthorized")
        
        # Validate event_date if provided
        if event_data.event_date:
            event_date = event_data.event_date
            if isinstance(event_date, str):
                event_date = datetime.fromisoformat(event_date.replace('Z', '+00:00'))
            
            if event_date.tzinfo is None:
                event_date = event_date.replace(tzinfo=timezone.utc)
            
            if event_date <= datetime.now(timezone.utc):
                raise ValueError("Event date must be in the future")
        
        # Update fields
        if event_data.title is not None:
            event.title = event_data.title
        if event_data.description is not None:
            event.description = event_data.description
        if event_data.location is not None:
            event.location = event_data.location
        if event_data.event_date is not None:
            event.event_date = event_data.event_date
        if event_data.card_id is not None:
            event.card_id = event_data.card_id
        if event_data.status is not None:
            # Validate status workflow
            valid_statuses = ["draft", "published", "completed", "cancelled"]
            if event_data.status not in valid_statuses:
                raise ValueError(f"Invalid status. Must be one of: {', '.join(valid_statuses)}")
            event.status = event_data.status
        
        event.updated_at = datetime.now(timezone.utc)
        db.commit()
        db.refresh(event)
        return event

    @staticmethod
    def delete_event(db: Session, event_id: str, host_id: str) -> bool:
        """Delete an event (host only)"""
        # First check if event exists at all
        event = db.query(Event).filter(Event.event_id == event_id).first()

        if not event:
            raise ValueError(f"Event not found: {event_id}")

        # Then check ownership
        if event.host_id != host_id:
            raise PermissionError(
                f"Unauthorized: event host is {event.host_id}, requester is {host_id}"
            )

        db.delete(event)
        db.commit()
        return True

    @staticmethod
    def get_event_stats(db: Session, event_id: str) -> EventStats:
        """Get event statistics — single query using conditional aggregation"""
        from sqlalchemy import func, case

        total_invitations = db.query(Invitation).filter(
            Invitation.event_id == event_id
        ).count()

        result = db.query(
            func.count(case((RSVP.response == "attending", 1))).label("attending"),
            func.count(case((RSVP.response == "not_attending", 1))).label("not_attending"),
            func.count(case((RSVP.response == "maybe", 1))).label("maybe"),
        ).join(Invitation).filter(Invitation.event_id == event_id).one()

        rsvp_pending = db.query(Invitation).filter(
            and_(Invitation.event_id == event_id, ~Invitation.rsvp.any())
        ).count()

        return EventStats(
            total_invitations=total_invitations,
            rsvp_attending=result.attending,
            rsvp_not_attending=result.not_attending,
            rsvp_maybe=result.maybe,
            rsvp_pending=rsvp_pending,
        )
