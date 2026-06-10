from datetime import datetime, timezone
from sqlalchemy.orm import Session
from sqlalchemy import and_, func
from app.models.rsvp import RSVP
from app.models.invitation import Invitation
from app.models.event import Event
from app.schemas.rsvp import RSVPResponse, RSVPSummary


class RSVPService:
    @staticmethod
    def submit_rsvp(db: Session, invitation_id: str, response_data: RSVPResponse, user_id: str = None) -> RSVP:
        """Submit an RSVP response"""
        # Validate invitation exists
        invitation = db.query(Invitation).filter(Invitation.invitation_id == invitation_id).first()
        if not invitation:
            raise ValueError("Invitation not found")
        
        # Check if RSVP already exists
        existing_rsvp = db.query(RSVP).filter(RSVP.invitation_id == invitation_id).first()
        if existing_rsvp:
            raise ValueError("RSVP already submitted for this invitation")
        
        # Validate response
        valid_responses = ["attending", "not_attending", "maybe"]
        if response_data.response not in valid_responses:
            raise ValueError(f"Invalid response. Must be one of: {', '.join(valid_responses)}")
        
        rsvp = RSVP(
            invitation_id=invitation_id,
            user_id=user_id,
            response=response_data.response,
            guest_count=response_data.guest_count,
            dietary_restrictions=response_data.dietary_restrictions,
            special_requests=response_data.special_requests,
            responded_at=datetime.now(timezone.utc)
        )
        db.add(rsvp)
        db.commit()
        db.refresh(rsvp)
        return rsvp

    @staticmethod
    def get_rsvp(db: Session, invitation_id: str) -> RSVP:
        """Get RSVP for an invitation"""
        return db.query(RSVP).filter(RSVP.invitation_id == invitation_id).first()

    @staticmethod
    def update_rsvp(db: Session, invitation_id: str, response_data: RSVPResponse) -> RSVP:
        """Update an RSVP response"""
        rsvp = db.query(RSVP).filter(RSVP.invitation_id == invitation_id).first()
        
        if not rsvp:
            raise ValueError("RSVP not found")
        
        # Validate response if provided
        if response_data.response:
            valid_responses = ["attending", "not_attending", "maybe"]
            if response_data.response not in valid_responses:
                raise ValueError(f"Invalid response. Must be one of: {', '.join(valid_responses)}")
            rsvp.response = response_data.response
        
        if response_data.guest_count is not None:
            rsvp.guest_count = response_data.guest_count
        
        if response_data.dietary_restrictions is not None:
            rsvp.dietary_restrictions = response_data.dietary_restrictions
        
        if response_data.special_requests is not None:
            rsvp.special_requests = response_data.special_requests
        
        rsvp.updated_at = datetime.now(timezone.utc)
        db.commit()
        db.refresh(rsvp)
        return rsvp

    @staticmethod
    def get_rsvp_summary(db: Session, event_id: str) -> RSVPSummary:
        """Get RSVP summary for an event — single query using conditional aggregation"""
        from sqlalchemy import case

        result = db.query(
            func.count(case((RSVP.response == "attending", 1))).label("attending"),
            func.count(case((RSVP.response == "not_attending", 1))).label("not_attending"),
            func.count(case((RSVP.response == "maybe", 1))).label("maybe"),
            func.coalesce(
                func.sum(case((RSVP.response == "attending", RSVP.guest_count))), 0
            ).label("total_guests"),
        ).join(Invitation).filter(Invitation.event_id == event_id).one()

        total_pending = db.query(func.count(Invitation.invitation_id)).filter(
            Invitation.event_id == event_id,
            ~Invitation.rsvp.any()
        ).scalar() or 0

        return RSVPSummary(
            total_attending=result.attending,
            total_not_attending=result.not_attending,
            total_maybe=result.maybe,
            total_pending=total_pending,
            total_guests=result.total_guests,
        )

    @staticmethod
    def list_rsvps(db: Session, event_id: str, skip: int = 0, limit: int = 20, response: str = None) -> list:
        """List RSVPs for an event"""
        query = db.query(RSVP).join(Invitation).filter(Invitation.event_id == event_id)
        
        if response:
            query = query.filter(RSVP.response == response)
        
        return query.offset(skip).limit(limit).all()
