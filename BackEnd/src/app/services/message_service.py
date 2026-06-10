from datetime import datetime, timezone
from sqlalchemy.orm import Session
from sqlalchemy import and_
from app.models.message import Message
from app.models.invitation import Invitation
from app.schemas.message import MessageCreate, MessageUpdate


class MessageService:
    @staticmethod
    def send_message(db: Session, message_data: MessageCreate, sender_id: str) -> Message:
        """Send a message in an invitation conversation"""
        # Validate invitation exists
        invitation = db.query(Invitation).filter(
            Invitation.invitation_id == message_data.invitation_id
        ).first()
        
        if not invitation:
            raise ValueError("Invitation not found")
        
        message = Message(
            invitation_id=message_data.invitation_id,
            sender_id=sender_id,
            recipient_id=message_data.recipient_id,
            content=message_data.content,
            message_type=message_data.message_type or "text",
            status="sent",
            sent_at=datetime.now(timezone.utc)
        )
        
        db.add(message)
        db.commit()
        db.refresh(message)
        return message

    @staticmethod
    def get_message(db: Session, message_id: str) -> Message:
        """Get a message by ID"""
        return db.query(Message).filter(Message.message_id == message_id).first()

    @staticmethod
    def list_messages(db: Session, invitation_id: str, skip: int = 0, limit: int = 50) -> list:
        """List all messages in an invitation conversation"""
        return db.query(Message).filter(
            Message.invitation_id == invitation_id
        ).order_by(Message.sent_at.desc()).offset(skip).limit(limit).all()

    @staticmethod
    def mark_as_delivered(db: Session, message_id: str) -> Message:
        """Mark message as delivered (WhatsApp double tick)"""
        message = db.query(Message).filter(Message.message_id == message_id).first()
        
        if not message:
            raise ValueError("Message not found")
        
        message.status = "delivered"
        message.delivered_at = datetime.now(timezone.utc)
        message.updated_at = datetime.now(timezone.utc)
        
        db.commit()
        db.refresh(message)
        return message

    @staticmethod
    def mark_as_read(db: Session, message_id: str) -> Message:
        """Mark message as read (WhatsApp blue tick)"""
        message = db.query(Message).filter(Message.message_id == message_id).first()
        
        if not message:
            raise ValueError("Message not found")
        
        message.status = "read"
        message.read_at = datetime.now(timezone.utc)
        message.updated_at = datetime.now(timezone.utc)
        
        db.commit()
        db.refresh(message)
        return message

    @staticmethod
    def mark_conversation_as_read(db: Session, invitation_id: str, user_id: str) -> int:
        """Mark all messages in a conversation as read"""
        messages = db.query(Message).filter(
            and_(
                Message.invitation_id == invitation_id,
                Message.recipient_id == user_id,
                Message.status != "read"
            )
        ).all()
        
        now = datetime.now(timezone.utc)
        for message in messages:
            message.status = "read"
            message.read_at = now
            message.updated_at = now
        
        db.commit()
        return len(messages)

    @staticmethod
    def edit_message(db: Session, message_id: str, new_content: str, user_id: str) -> Message:
        """Edit a message (only sender can edit)"""
        message = db.query(Message).filter(Message.message_id == message_id).first()
        
        if not message:
            raise ValueError("Message not found")
        
        if message.sender_id != user_id:
            raise ValueError("Only sender can edit message")
        
        message.content = new_content
        message.is_edited = True
        message.edited_at = datetime.now(timezone.utc)
        message.updated_at = datetime.now(timezone.utc)
        
        db.commit()
        db.refresh(message)
        return message

    @staticmethod
    def delete_message(db: Session, message_id: str, user_id: str) -> bool:
        """Delete a message (only sender can delete)"""
        message = db.query(Message).filter(Message.message_id == message_id).first()
        
        if not message:
            raise ValueError("Message not found")
        
        if message.sender_id != user_id:
            raise ValueError("Only sender can delete message")
        
        db.delete(message)
        db.commit()
        return True

    @staticmethod
    def get_unread_count(db: Session, invitation_id: str, user_id: str) -> int:
        """Get count of unread messages for a user in a conversation"""
        return db.query(Message).filter(
            and_(
                Message.invitation_id == invitation_id,
                Message.recipient_id == user_id,
                Message.status != "read"
            )
        ).count()

    @staticmethod
    def get_conversation_preview(db: Session, invitation_id: str) -> dict:
        """Get last message and unread count for conversation preview"""
        last_message = db.query(Message).filter(
            Message.invitation_id == invitation_id
        ).order_by(Message.sent_at.desc()).first()
        
        if not last_message:
            return {"last_message": None, "unread_count": 0}
        
        return {
            "last_message": {
                "content": last_message.content,
                "sender_id": last_message.sender_id,
                "sent_at": last_message.sent_at,
                "status": last_message.status
            },
            "unread_count": db.query(Message).filter(
                and_(
                    Message.invitation_id == invitation_id,
                    Message.status != "read"
                )
            ).count()
        }
