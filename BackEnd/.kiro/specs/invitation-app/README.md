# Invitation App Specification

## Quick Overview

The Invitation App is a comprehensive event management and invitation system with:
- **Frontend**: Flutter mobile application
- **Backend**: FastAPI REST API
- **Database**: PostgreSQL with relational schema
- **Key Features**: Event creation, invitation management, RSVP tracking, reminder system

## Specification Files

### design.md
Comprehensive technical design document including:
- System architecture with component diagrams
- Complete data models and database schema
- API endpoint specifications
- Flutter-FastAPI integration points
- Design decisions and rationale
- Error handling strategies
- Testing and performance considerations
- Security and compliance measures

### tasks.md
Implementation task breakdown organized by phases:
1. Backend API Development (6 services)
2. Database & Models
3. External Integrations (Email & SMS)
4. Flutter Frontend Development
5. Testing (Unit, Integration, API Contract)
6. Deployment & Documentation

## Key Components

### Backend Services
1. **Authentication Service**: User registration, login, JWT tokens, OTP verification
2. **Event Service**: Event CRUD, status management, statistics
3. **Invitation Service**: Invitation creation, sending, bulk operations, status tracking
4. **RSVP Service**: Response submission, tracking, summaries
5. **Template Service**: Card template management (free and premium)
6. **Reminder Service**: Automated reminder scheduling and sending

### Data Models
- **User**: User accounts with verification status
- **Event**: Events with host, date, location, status
- **Invitation**: Invitations with recipient contact, template, status
- **RSVP**: Guest responses with guest count and preferences
- **Template**: Card designs with content and premium flag
- **Reminder**: Scheduled reminders with timing and delivery tracking

### API Endpoints
- Authentication: Register, Login, Verify OTP, Refresh Token, Logout
- Events: CRUD operations, statistics, filtering
- Invitations: CRUD, bulk send, resend, status tracking
- RSVPs: Submit, update, summary, filtering
- Templates: List, retrieve, create custom
- Reminders: Schedule, send, manage, cancel

## Integration Architecture

```
Flutter App ←→ FastAPI Backend ←→ PostgreSQL Database
                     ↓
              Email/SMS Services
```

### Key Flows
1. **Event Creation**: User creates event → API stores → Returns event_id
2. **Invitation Sending**: Select recipients & template → Bulk send → Email/SMS delivery
3. **RSVP Submission**: Guest receives link → Submits response → API stores → Host sees update
4. **Reminder System**: Pre-calculated scheduling → Background job sends → Tracks delivery

## Database Schema Highlights

- **6 main tables**: users, events, invitations, rsvps, templates, reminders
- **Relationships**: Proper foreign keys with CASCADE delete
- **Indexes**: Performance optimization on frequently queried columns
- **Timestamps**: created_at, updated_at on all tables
- **Status Tracking**: Workflow states for events, invitations, reminders

## Security Features

- JWT authentication with 1-hour expiration
- Bcrypt password hashing (cost factor 12)
- OTP verification for phone numbers
- Role-based access control (host vs guest)
- Input validation and sanitization
- HTTPS/TLS for all communications
- GDPR-compliant data deletion

## Performance Optimizations

- Database indexes on key columns
- Pagination for list endpoints (default 20, max 100)
- Response caching for templates (24-hour TTL)
- Bulk operations for invitation sending
- Asynchronous task queue for reminders and notifications
- Connection pooling with SQLAlchemy

## Testing Strategy

- **Unit Tests**: Service methods in isolation with mocks
- **Integration Tests**: Complete workflows with test database
- **Property-Based Tests**: Invariant validation using fast-check/Hypothesis
- **API Contract Tests**: Flutter-FastAPI integration verification
- **Target Coverage**: 80%+ code coverage

## External Dependencies

### Backend
- FastAPI, SQLAlchemy, Pydantic, python-jose, passlib
- Email service (SendGrid/AWS SES)
- SMS service (Twilio/AWS SNS)
- Optional: Celery + Redis for async tasks

### Frontend
- Flutter, Provider (state management)
- flutter_secure_storage, http, intl
- flutter_local_notifications, share_plus, url_launcher

## Implementation Phases

1. **Phase 1**: Backend API services (6 services)
2. **Phase 2**: Database setup and model enhancements
3. **Phase 3**: Email and SMS integrations
4. **Phase 4**: Flutter frontend development
5. **Phase 5**: Comprehensive testing
6. **Phase 6**: Deployment and documentation

## Next Steps

1. Review the design.md for detailed architecture and specifications
2. Review tasks.md for implementation breakdown
3. Begin Phase 1 backend development with authentication service
4. Set up PostgreSQL database and run migrations
5. Implement each service following the API specifications
6. Integrate external email/SMS services
7. Develop Flutter frontend screens
8. Execute comprehensive testing
9. Deploy to production

## Design Decisions Summary

- **UUID Primary Keys**: Distributed system compatibility and security
- **JWT Authentication**: Stateless, scalable, mobile-friendly
- **Hard Deletes with CASCADE**: Data integrity and GDPR compliance
- **Invitation Status Workflow**: Tracks lifecycle and enables retry logic
- **Separate Template Model**: Flexible design with free/premium support
- **One-to-One RSVP**: Ensures consistency and simplifies queries
- **Pre-calculated Reminder Scheduling**: Efficient database queries
- **Dual Contact Support**: Email and SMS for flexibility and reliability
