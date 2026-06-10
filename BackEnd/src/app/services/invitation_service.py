from datetime import datetime, timezone
from sqlalchemy.orm import Session
from sqlalchemy import and_
from app.models.invitation import Invitation
from app.models.event import Event
from app.models.user import User
from app.schemas.invitation import InvitationCreate, BulkSendRequest, BulkSendResult


class InvitationService:
    @staticmethod
    def _get_card_price_and_currency(db: Session, card_id: str, sender_id: str):
        """Get card price and sender's preferred currency"""
        from app.models.invitation_card import InvitationCard
        card = db.query(InvitationCard).filter(InvitationCard.card_id == card_id).first()
        if not card or not card.is_premium:
            return 0, "USD"
        user = db.query(User).filter(User.user_id == sender_id).first()
        currency = user.preferred_currency if user else "USD"
        return card.price, currency

    @staticmethod
    def create_invitation(db: Session, invitation_data: InvitationCreate, sender_id: str) -> Invitation:
        """Create a new invitation. Bills once per invitee if a premium card is used."""
        # Validate event exists
        event = db.query(Event).filter(Event.event_id == invitation_data.event_id).first()
        if not event:
            raise ValueError("Event not found")

        # Validate at least one contact method
        if not invitation_data.recipient_email and not invitation_data.recipient_phone:
            raise ValueError("Either recipient_email or recipient_phone must be provided")

        # Validate audience_type
        valid_audience_types = ["all", "men", "ladies", "children"]
        audience_type = invitation_data.audience_type or "all"
        if audience_type not in valid_audience_types:
            raise ValueError(f"Invalid audience_type. Must be one of: {', '.join(valid_audience_types)}")

        # Determine card and billing
        card_id = invitation_data.card_id or event.card_id
        billed_amount = 0
        billed_currency = "USD"
        is_billed = False

        if card_id:
            billed_amount, billed_currency = InvitationService._get_card_price_and_currency(
                db, card_id, sender_id
            )
            if billed_amount > 0:
                is_billed = True  # Mark as billed (mock — integrate real payment gateway here)

        invitation = Invitation(
            event_id=invitation_data.event_id,
            sender_id=sender_id,
            recipient_name=invitation_data.recipient_name,
            recipient_email=invitation_data.recipient_email,
            recipient_phone=invitation_data.recipient_phone,
            audience_type=audience_type,
            guest_count=invitation_data.guest_count or 1,
            template_id=invitation_data.template_id,
            card_id=card_id,
            billed_amount=billed_amount,
            billed_currency=billed_currency,
            is_billed=is_billed,
            status="sent",
            sent_at=datetime.now(timezone.utc),
        )
        db.add(invitation)
        db.commit()
        db.refresh(invitation)
        return invitation

    @staticmethod
    def get_invitation(db: Session, invitation_id: str) -> Invitation:
        """Get invitation by ID"""
        return db.query(Invitation).filter(Invitation.invitation_id == invitation_id).first()

    @staticmethod
    def list_invitations(db: Session, event_id: str, skip: int = 0, limit: int = 20, status: str = None, audience_type: str = None) -> list:
        """List invitations for an event with optional filtering"""
        query = db.query(Invitation).filter(Invitation.event_id == event_id)
        
        if status:
            query = query.filter(Invitation.status == status)
        
        if audience_type:
            query = query.filter(Invitation.audience_type == audience_type)
        
        return query.offset(skip).limit(limit).all()

    @staticmethod
    def send_invitation(db: Session, invitation_id: str) -> bool:
        """Send a single invitation"""
        invitation = db.query(Invitation).filter(Invitation.invitation_id == invitation_id).first()
        
        if not invitation:
            raise ValueError("Invitation not found")
        
        # Update status to sent
        invitation.status = "sent"
        invitation.sent_at = datetime.now(timezone.utc)
        invitation.updated_at = datetime.now(timezone.utc)
        
        db.commit()
        db.refresh(invitation)
        
        # TODO: Integrate with email/SMS service
        # For now, just mark as sent
        return True

    @staticmethod
    def bulk_send_invitations(db: Session, bulk_data: BulkSendRequest, sender_id: str) -> BulkSendResult:
        """Send multiple invitations in bulk"""
        # Validate event exists
        event = db.query(Event).filter(Event.event_id == bulk_data.event_id).first()
        if not event:
            raise ValueError("Event not found")
        
        sent_count = 0
        failed_count = 0
        results = []
        
        for recipient in bulk_data.recipients:
            try:
                email = recipient.get("email")
                phone = recipient.get("phone")
                
                if not email and not phone:
                    failed_count += 1
                    results.append({"status": "failed", "reason": "No email or phone provided"})
                    continue
                
                invitation = Invitation(
                    event_id=bulk_data.event_id,
                    sender_id=sender_id,
                    recipient_email=email,
                    recipient_phone=phone,
                    template_id=bulk_data.template_id,
                    status="sent",
                    sent_at=datetime.now(timezone.utc)
                )
                db.add(invitation)
                sent_count += 1
                results.append({"status": "sent", "recipient": email or phone})
                
            except Exception as e:
                failed_count += 1
                results.append({"status": "failed", "reason": str(e)})
        
        db.commit()
        
        # TODO: Integrate with email/SMS service for actual sending
        
        return BulkSendResult(
            sent_count=sent_count,
            failed_count=failed_count,
            results=results
        )

    @staticmethod
    def resend_invitation(db: Session, invitation_id: str) -> bool:
        """Resend an invitation"""
        invitation = db.query(Invitation).filter(Invitation.invitation_id == invitation_id).first()
        
        if not invitation:
            raise ValueError("Invitation not found")
        
        invitation.status = "sent"
        invitation.sent_at = datetime.now(timezone.utc)
        invitation.updated_at = datetime.now(timezone.utc)
        
        db.commit()
        db.refresh(invitation)
        
        # TODO: Integrate with email/SMS service
        return True

    @staticmethod
    def update_invitation_status(db: Session, invitation_id: str, status: str) -> Invitation:
        """Update invitation status"""
        invitation = db.query(Invitation).filter(Invitation.invitation_id == invitation_id).first()
        
        if not invitation:
            raise ValueError("Invitation not found")
        
        # Validate status workflow
        valid_statuses = ["pending", "sent", "opened", "bounced", "failed"]
        if status not in valid_statuses:
            raise ValueError(f"Invalid status. Must be one of: {', '.join(valid_statuses)}")
        
        invitation.status = status
        invitation.updated_at = datetime.now(timezone.utc)
        
        db.commit()
        db.refresh(invitation)
        return invitation

    @staticmethod
    def delete_invitation(db: Session, invitation_id: str) -> bool:
        """Delete an invitation"""
        invitation = db.query(Invitation).filter(Invitation.invitation_id == invitation_id).first()
        
        if not invitation:
            raise ValueError("Invitation not found")
        
        db.delete(invitation)
        db.commit()
        return True
