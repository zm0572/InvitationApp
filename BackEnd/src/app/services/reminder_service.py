from datetime import datetime, timezone, timedelta
from sqlalchemy.orm import Session
from sqlalchemy import and_
from app.models.reminder import Reminder
from app.models.event import Event
from app.schemas.reminder import ReminderCreate, ReminderUpdate, ReminderResult


class ReminderService:
    @staticmethod
    def schedule_reminder(db: Session, reminder_data: ReminderCreate) -> Reminder:
        """Schedule a reminder for an event"""
        # Validate event exists
        event = db.query(Event).filter(Event.event_id == reminder_data.event_id).first()
        if not event:
            raise ValueError("Event not found")
        
        # Validate reminder_type
        valid_types = ["email", "sms"]
        if reminder_data.reminder_type not in valid_types:
            raise ValueError(f"Invalid reminder_type. Must be one of: {', '.join(valid_types)}")
        
        # Calculate scheduled_at based on event_date and send_before_days
        scheduled_at = event.event_date - timedelta(days=reminder_data.send_before_days)
        
        # Ensure scheduled_at is in the future
        if scheduled_at <= datetime.now(timezone.utc):
            raise ValueError("Reminder scheduled_at must be in the future")
        
        reminder = Reminder(
            event_id=reminder_data.event_id,
            reminder_type=reminder_data.reminder_type,
            send_before_days=reminder_data.send_before_days,
            message=reminder_data.message,
            status="scheduled",
            scheduled_at=scheduled_at
        )
        db.add(reminder)
        db.commit()
        db.refresh(reminder)
        return reminder

    @staticmethod
    def get_reminder(db: Session, reminder_id: str) -> Reminder:
        """Get reminder by ID"""
        return db.query(Reminder).filter(Reminder.reminder_id == reminder_id).first()

    @staticmethod
    def list_reminders(db: Session, event_id: str) -> list:
        """List reminders for an event"""
        return db.query(Reminder).filter(Reminder.event_id == event_id).all()

    @staticmethod
    def update_reminder(db: Session, reminder_id: str, reminder_data: ReminderUpdate) -> Reminder:
        """Update a reminder"""
        reminder = db.query(Reminder).filter(Reminder.reminder_id == reminder_id).first()
        
        if not reminder:
            raise ValueError("Reminder not found")
        
        if reminder_data.send_before_days is not None:
            # Recalculate scheduled_at
            event = db.query(Event).filter(Event.event_id == reminder.event_id).first()
            if event:
                reminder.scheduled_at = event.event_date - timedelta(days=reminder_data.send_before_days)
            reminder.send_before_days = reminder_data.send_before_days
        
        if reminder_data.message is not None:
            reminder.message = reminder_data.message
        
        db.commit()
        db.refresh(reminder)
        return reminder

    @staticmethod
    def cancel_reminder(db: Session, reminder_id: str) -> bool:
        """Cancel a reminder"""
        reminder = db.query(Reminder).filter(Reminder.reminder_id == reminder_id).first()
        
        if not reminder:
            raise ValueError("Reminder not found")
        
        db.delete(reminder)
        db.commit()
        return True

    @staticmethod
    def send_reminders(db: Session, event_id: str) -> ReminderResult:
        """Send all pending reminders for an event"""
        reminders = db.query(Reminder).filter(
            and_(
                Reminder.event_id == event_id,
                Reminder.status == "scheduled",
                Reminder.scheduled_at <= datetime.now(timezone.utc)
            )
        ).all()
        
        sent_count = 0
        failed_count = 0
        
        for reminder in reminders:
            try:
                # TODO: Integrate with email/SMS service
                reminder.status = "sent"
                reminder.sent_at = datetime.now(timezone.utc)
                sent_count += 1
            except Exception as e:
                reminder.status = "failed"
                failed_count += 1
        
        db.commit()
        
        return ReminderResult(
            sent_count=sent_count,
            failed_count=failed_count
        )

    @staticmethod
    def get_reminder_status(db: Session, event_id: str) -> list:
        """Get status of all reminders for an event"""
        return db.query(Reminder).filter(Reminder.event_id == event_id).all()
