# Design Document: Invitation App

## Overview

The Invitation App is a comprehensive event management and invitation system that enables users to create events, manage invitation lists, send personalized invitations with selected card templates, track RSVP responses, and send automated reminders. The system consists of a Flutter mobile frontend and a FastAPI backend with a relational database, providing a seamless experience for event hosts and guests.

## Architecture

```mermaid
graph TB
    subgraph Client["Client Layer"]
        Flutter["Flutter Mobile App"]
    end
    
    subgraph API["API Layer"]
        FastAPI["FastAPI Backend"]
        Auth["Authentication Service"]
        EventSvc["Event Service"]
        InvitationSvc["Invitation Service"]
        RSVPSvc["RSVP Service"]
        ReminderSvc["Reminder Service"]
    end
    
    subgraph Data["Data Layer"]
        DB["PostgreSQL Database"]
        Cache["Redis Cache (optional)"]
    end
    
    subgraph External["External Services"]
        EmailSvc["Email Service"]
        SMSSvc["SMS Service"]
    end
    
    Flutter -->|HTTP/REST| FastAPI
    FastAPI --> Auth
    FastAPI --> EventSvc
    FastAPI --> InvitationSvc
    FastAPI --> RSVPSvc
    FastAPI --> ReminderSvc
    
    EventSvc --> DB
    InvitationSvc --> DB
    RSVPSvc --> DB
    ReminderSvc --> DB
    
    InvitationSvc --> EmailSvc
    InvitationSvc --> SMSSvc
    ReminderSvc --> EmailSvc
    ReminderSvc --> SMSSvc
```

## Components and Interfaces

### 1. Authentication Service

**Purpose**: Manage user registration, login, token generation, and session management.

**Interface**:
```python
class AuthService:
    def register(user_data: UserRegister) -> User
    def login(credentials: LoginCredentials) -> TokenResponse
    def verify_token(token: str) -> User
    def refresh_token(refresh_token: str) -> TokenResponse
    def logout(user_id: str) -> bool
```

**Responsibilities**:
- User registration and email/phone verification
- JWT token generation and validation
- Password hashing and security
- OTP generation for phone verification

### 2. Event Service

**Purpose**: Handle event creation, retrieval, updates, and deletion.

**Interface**:
```python
class EventService:
    def create_event(event_data: EventCreate, host_id: str) -> Event
    def get_event(event_id: str) -> Event
    def list_events(host_id: str, filters: EventFilters) -> List[Event]
    def update_event(event_id: str, event_data: EventUpdate) -> Event
    def delete_event(event_id: str) -> bool
    def get_event_stats(event_id: str) -> EventStats
```

**Responsibilities**:
- Create and manage events with date, location, description
- Track event status (draft, published, completed, cancelled)
- Retrieve event details and statistics
- Enforce authorization (only host can modify)

### 3. Invitation Service

**Purpose**: Manage invitation creation, sending, and tracking.

**Interface**:
```python
class InvitationService:
    def create_invitation(invitation_data: InvitationCreate) -> Invitation
    def send_invitation(invitation_id: str, template_id: str) -> bool
    def bulk_send_invitations(event_id: str, recipient_list: List[str], template_id: str) -> BulkSendResult
    def get_invitation(invitation_id: str) -> Invitation
    def list_invitations(event_id: str, filters: InvitationFilters) -> List[Invitation]
    def resend_invitation(invitation_id: str) -> bool
    def update_invitation_status(invitation_id: str, status: str) -> Invitation
```

**Responsibilities**:
- Create invitations with recipient contact info
- Send invitations via email or SMS with selected card template
- Track invitation delivery status
- Support bulk sending operations
- Manage invitation lifecycle (pending, sent, opened, bounced)

### 4. RSVP Service

**Purpose**: Handle RSVP responses and tracking.

**Interface**:
```python
class RSVPService:
    def submit_rsvp(invitation_id: str, response: RSVPResponse) -> RSVP
    def get_rsvp(invitation_id: str) -> RSVP
    def update_rsvp(invitation_id: str, response: RSVPResponse) -> RSVP
    def get_rsvp_summary(event_id: str) -> RSVPSummary
    def list_rsvps(event_id: str, filters: RSVPFilters) -> List[RSVP]
```

**Responsibilities**:
- Accept and store RSVP responses (attending, not attending, maybe)
- Track response timestamps
- Generate RSVP summaries and statistics
- Support guest count tracking

### 5. Reminder Service

**Purpose**: Send automated reminders to guests.

**Interface**:
```python
class ReminderService:
    def schedule_reminder(event_id: str, reminder_config: ReminderConfig) -> Reminder
    def send_reminders(event_id: str) -> ReminderResult
    def get_reminder_status(event_id: str) -> List[ReminderStatus]
    def cancel_reminder(reminder_id: str) -> bool
```

**Responsibilities**:
- Schedule reminders at configurable intervals (e.g., 1 week, 3 days, 1 day before)
- Send reminders via email or SMS
- Track reminder delivery status
- Support custom reminder messages

### 6. Card/Template Service

**Purpose**: Manage invitation card templates (purchased or free).

**Interface**:
```python
class TemplateService:
    def get_templates(filter_type: str) -> List[Template]
    def get_template(template_id: str) -> Template
    def create_custom_template(template_data: TemplateCreate) -> Template
    def get_user_purchased_templates(user_id: str) -> List[Template]
```

**Responsibilities**:
- Provide free and premium card templates
- Track template ownership and purchases
- Support template customization
- Manage template content and styling

## Data Models

### User Model

```python
class User:
    user_id: UUID (Primary Key)
    name: String(100)
    email: String(150) (Unique)
    phone: String(20)
    password_hash: String
    is_verified: Boolean
    created_at: DateTime
    updated_at: DateTime
    
    Relationships:
    - events: One-to-Many (Event)
    - templates: One-to-Many (Template)
    - rsvps: One-to-Many (RSVP)
```

**Validation Rules**:
- Email must be unique and valid format
- Phone must be valid international format
- Name must be non-empty
- Password must meet security requirements

### Event Model

```python
class Event:
    event_id: UUID (Primary Key)
    host_id: UUID (Foreign Key -> User)
    title: String(200)
    description: Text
    location: String(255)
    event_date: DateTime
    event_type: String (e.g., wedding, birthday, corporate)
    status: String (draft, published, completed, cancelled)
    created_at: DateTime
    updated_at: DateTime
    
    Relationships:
    - host: Many-to-One (User)
    - invitations: One-to-Many (Invitation)
    - reminders: One-to-Many (Reminder)
```

**Validation Rules**:
- event_date must be in the future
- title must be non-empty
- host_id must reference valid user
- status transitions must follow valid workflow

### Invitation Model

```python
class Invitation:
    invitation_id: UUID (Primary Key)
    event_id: UUID (Foreign Key -> Event)
    sender_id: UUID (Foreign Key -> User)
    recipient_email: String(150)
    recipient_phone: String(20)
    template_id: UUID (Foreign Key -> Template)
    status: String (pending, sent, opened, bounced, failed)
    sent_at: DateTime
    opened_at: DateTime (nullable)
    created_at: DateTime
    updated_at: DateTime
    
    Relationships:
    - event: Many-to-One (Event)
    - sender: Many-to-One (User)
    - template: Many-to-One (Template)
    - rsvp: One-to-One (RSVP)
```

**Validation Rules**:
- recipient_email or recipient_phone must be provided
- template_id must reference valid template
- status transitions: pending -> sent -> (opened|bounced|failed)
- sent_at must be set when status changes to sent

### RSVP Model

```python
class RSVP:
    rsvp_id: UUID (Primary Key)
    invitation_id: UUID (Foreign Key -> Invitation, Unique)
    user_id: UUID (Foreign Key -> User, nullable)
    response: String (attending, not_attending, maybe)
    guest_count: Integer (default 1)
    dietary_restrictions: Text (nullable)
    special_requests: Text (nullable)
    responded_at: DateTime
    created_at: DateTime
    updated_at: DateTime
    
    Relationships:
    - invitation: One-to-One (Invitation)
    - user: Many-to-One (User)
```

**Validation Rules**:
- response must be one of: attending, not_attending, maybe
- guest_count must be positive integer
- responded_at must be set when response is submitted
- One RSVP per invitation

### Template Model

```python
class Template:
    template_id: UUID (Primary Key)
    name: String(100)
    description: Text
    content: JSON (card design, styling, layout)
    is_premium: Boolean
    created_by: UUID (Foreign Key -> User)
    created_at: DateTime
    updated_at: DateTime
    
    Relationships:
    - author: Many-to-One (User)
    - invitations: One-to-Many (Invitation)
```

**Validation Rules**:
- name must be non-empty
- content must be valid JSON
- created_by must reference valid user

### Reminder Model

```python
class Reminder:
    reminder_id: UUID (Primary Key)
    event_id: UUID (Foreign Key -> Event)
    reminder_type: String (email, sms)
    send_before_days: Integer (e.g., 7, 3, 1)
    message: Text
    status: String (scheduled, sent, failed)
    scheduled_at: DateTime
    sent_at: DateTime (nullable)
    created_at: DateTime
    
    Relationships:
    - event: Many-to-One (Event)
```

**Validation Rules**:
- send_before_days must be positive
- reminder_type must be email or sms
- scheduled_at must be calculated based on event_date and send_before_days

## API Endpoints and Specifications

### Authentication Endpoints

```
POST /api/v1/auth/register
  Request: { name, email, phone, password }
  Response: { user_id, email, name, token }
  Status: 201 Created

POST /api/v1/auth/login
  Request: { email, password }
  Response: { access_token, refresh_token, user }
  Status: 200 OK

POST /api/v1/auth/verify-otp
  Request: { phone, otp }
  Response: { is_verified }
  Status: 200 OK

POST /api/v1/auth/refresh
  Request: { refresh_token }
  Response: { access_token }
  Status: 200 OK

POST /api/v1/auth/logout
  Request: {}
  Response: { message }
  Status: 200 OK
```

### Event Endpoints

```
POST /api/v1/events
  Request: { title, description, location, event_date, event_type }
  Response: Event object
  Status: 201 Created
  Auth: Required

GET /api/v1/events/{event_id}
  Response: Event object with stats
  Status: 200 OK
  Auth: Required

GET /api/v1/events
  Query: ?skip=0&limit=10&status=published
  Response: List[Event]
  Status: 200 OK
  Auth: Required

PUT /api/v1/events/{event_id}
  Request: { title, description, location, event_date, status }
  Response: Event object
  Status: 200 OK
  Auth: Required (host only)

DELETE /api/v1/events/{event_id}
  Response: { message }
  Status: 204 No Content
  Auth: Required (host only)

GET /api/v1/events/{event_id}/stats
  Response: { total_invitations, rsvp_attending, rsvp_not_attending, rsvp_maybe, rsvp_pending }
  Status: 200 OK
  Auth: Required
```

### Invitation Endpoints

```
POST /api/v1/invitations
  Request: { event_id, recipient_email, recipient_phone, template_id }
  Response: Invitation object
  Status: 201 Created
  Auth: Required

POST /api/v1/invitations/bulk-send
  Request: { event_id, recipients: List[{ email, phone }], template_id }
  Response: { sent_count, failed_count, results }
  Status: 200 OK
  Auth: Required

GET /api/v1/invitations/{invitation_id}
  Response: Invitation object with RSVP
  Status: 200 OK
  Auth: Required

GET /api/v1/events/{event_id}/invitations
  Query: ?skip=0&limit=20&status=sent
  Response: List[Invitation]
  Status: 200 OK
  Auth: Required

PUT /api/v1/invitations/{invitation_id}/resend
  Request: {}
  Response: { message, sent_at }
  Status: 200 OK
  Auth: Required

DELETE /api/v1/invitations/{invitation_id}
  Response: { message }
  Status: 204 No Content
  Auth: Required
```

### RSVP Endpoints

```
POST /api/v1/rsvps
  Request: { invitation_id, response, guest_count, dietary_restrictions, special_requests }
  Response: RSVP object
  Status: 201 Created
  Auth: Optional (guest can submit without auth)

GET /api/v1/rsvps/{invitation_id}
  Response: RSVP object
  Status: 200 OK
  Auth: Required

PUT /api/v1/rsvps/{invitation_id}
  Request: { response, guest_count, dietary_restrictions, special_requests }
  Response: RSVP object
  Status: 200 OK
  Auth: Optional

GET /api/v1/events/{event_id}/rsvps/summary
  Response: { total_attending, total_not_attending, total_maybe, total_pending, total_guests }
  Status: 200 OK
  Auth: Required

GET /api/v1/events/{event_id}/rsvps
  Query: ?response=attending&skip=0&limit=20
  Response: List[RSVP]
  Status: 200 OK
  Auth: Required
```

### Template Endpoints

```
GET /api/v1/templates
  Query: ?type=free&skip=0&limit=10
  Response: List[Template]
  Status: 200 OK
  Auth: Optional

GET /api/v1/templates/{template_id}
  Response: Template object
  Status: 200 OK
  Auth: Optional

GET /api/v1/templates/user/purchased
  Response: List[Template]
  Status: 200 OK
  Auth: Required

POST /api/v1/templates
  Request: { name, description, content }
  Response: Template object
  Status: 201 Created
  Auth: Required
```

### Reminder Endpoints

```
POST /api/v1/reminders
  Request: { event_id, reminder_type, send_before_days, message }
  Response: Reminder object
  Status: 201 Created
  Auth: Required

GET /api/v1/events/{event_id}/reminders
  Response: List[Reminder]
  Status: 200 OK
  Auth: Required

PUT /api/v1/reminders/{reminder_id}
  Request: { send_before_days, message }
  Response: Reminder object
  Status: 200 OK
  Auth: Required

DELETE /api/v1/reminders/{reminder_id}
  Response: { message }
  Status: 204 No Content
  Auth: Required

POST /api/v1/reminders/{reminder_id}/send
  Request: {}
  Response: { sent_count, failed_count }
  Status: 200 OK
  Auth: Required
```

## Database Schema

```sql
-- Users Table
CREATE TABLE users (
    user_id VARCHAR(36) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    phone VARCHAR(20),
    password_hash VARCHAR(255) NOT NULL,
    is_verified BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Events Table
CREATE TABLE events (
    event_id VARCHAR(36) PRIMARY KEY,
    host_id VARCHAR(36) NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    location VARCHAR(255),
    event_date TIMESTAMP WITH TIME ZONE NOT NULL,
    event_type VARCHAR(50),
    status VARCHAR(20) DEFAULT 'draft',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Templates Table
CREATE TABLE templates (
    template_id VARCHAR(36) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    content TEXT NOT NULL,
    is_premium BOOLEAN DEFAULT FALSE,
    created_by VARCHAR(36) NOT NULL REFERENCES users(user_id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Invitations Table
CREATE TABLE invitations (
    invitation_id VARCHAR(36) PRIMARY KEY,
    event_id VARCHAR(36) NOT NULL REFERENCES events(event_id) ON DELETE CASCADE,
    sender_id VARCHAR(36) NOT NULL REFERENCES users(user_id),
    recipient_email VARCHAR(150),
    recipient_phone VARCHAR(20),
    template_id VARCHAR(36) REFERENCES templates(template_id),
    status VARCHAR(20) DEFAULT 'pending',
    sent_at TIMESTAMP WITH TIME ZONE,
    opened_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- RSVPs Table
CREATE TABLE rsvps (
    rsvp_id VARCHAR(36) PRIMARY KEY,
    invitation_id VARCHAR(36) UNIQUE NOT NULL REFERENCES invitations(invitation_id) ON DELETE CASCADE,
    user_id VARCHAR(36) REFERENCES users(user_id),
    response VARCHAR(20) NOT NULL,
    guest_count INTEGER DEFAULT 1,
    dietary_restrictions TEXT,
    special_requests TEXT,
    responded_at TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Reminders Table
CREATE TABLE reminders (
    reminder_id VARCHAR(36) PRIMARY KEY,
    event_id VARCHAR(36) NOT NULL REFERENCES events(event_id) ON DELETE CASCADE,
    reminder_type VARCHAR(20) NOT NULL,
    send_before_days INTEGER NOT NULL,
    message TEXT,
    status VARCHAR(20) DEFAULT 'scheduled',
    scheduled_at TIMESTAMP WITH TIME ZONE NOT NULL,
    sent_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for performance
CREATE INDEX idx_events_host_id ON events(host_id);
CREATE INDEX idx_invitations_event_id ON invitations(event_id);
CREATE INDEX idx_invitations_sender_id ON invitations(sender_id);
CREATE INDEX idx_invitations_status ON invitations(status);
CREATE INDEX idx_rsvps_invitation_id ON rsvps(invitation_id);
CREATE INDEX idx_reminders_event_id ON reminders(event_id);
CREATE INDEX idx_reminders_scheduled_at ON reminders(scheduled_at);
```

## Flutter-FastAPI Integration Points

### 1. Authentication Flow

```
Flutter App
  ↓
  POST /api/v1/auth/register or /api/v1/auth/login
  ↓
FastAPI Backend
  ↓
  Generate JWT token
  ↓
  Return token to Flutter
  ↓
Flutter stores token in secure storage
  ↓
All subsequent requests include Authorization header: Bearer {token}
```

### 2. Event Creation Flow

```
Flutter UI (Event Creation Form)
  ↓
  POST /api/v1/events with event details
  ↓
FastAPI validates and creates event
  ↓
  Returns event_id
  ↓
Flutter navigates to invitation management screen
```

### 3. Invitation Sending Flow

```
Flutter UI (Select Recipients & Template)
  ↓
  POST /api/v1/invitations/bulk-send
  ↓
FastAPI processes bulk send:
  - Creates invitation records
  - Sends via email/SMS service
  - Updates invitation status
  ↓
  Returns result with sent/failed counts
  ↓
Flutter displays confirmation
```

### 4. RSVP Submission Flow

```
Guest receives invitation (email/SMS with link)
  ↓
  Opens link in Flutter app or web
  ↓
  Submits RSVP response
  ↓
  POST /api/v1/rsvps
  ↓
FastAPI stores RSVP response
  ↓
  Returns confirmation
  ↓
Flutter displays thank you message
```

### 5. Real-time Updates (Optional Enhancement)

```
Flutter app polls GET /api/v1/events/{event_id}/stats
  ↓
  Every 30 seconds or on-demand
  ↓
FastAPI returns updated RSVP counts
  ↓
Flutter updates UI with live statistics
```

## Key Design Decisions and Rationale

### 1. UUID for Primary Keys
- **Decision**: Use UUID (String(36)) for all primary keys
- **Rationale**: Provides distributed system compatibility, prevents ID enumeration attacks, and allows offline record creation

### 2. JWT Authentication
- **Decision**: Use JWT tokens for stateless authentication
- **Rationale**: Scalable, doesn't require server-side session storage, works well with mobile apps and distributed systems

### 3. Soft Deletes vs Hard Deletes
- **Decision**: Use hard deletes with CASCADE for data integrity
- **Rationale**: Simplifies queries, maintains referential integrity, and aligns with GDPR compliance for user data deletion

### 4. Invitation Status Workflow
- **Decision**: pending → sent → (opened|bounced|failed)
- **Rationale**: Tracks invitation lifecycle, enables retry logic, and provides visibility into delivery status

### 5. Template System
- **Decision**: Separate Template model with JSON content storage
- **Rationale**: Allows flexible card design, supports both free and premium templates, enables customization

### 6. RSVP Tracking
- **Decision**: One-to-One relationship between Invitation and RSVP
- **Rationale**: Ensures one response per invitation, simplifies queries, maintains data consistency

### 7. Reminder Scheduling
- **Decision**: Pre-calculate scheduled_at based on event_date and send_before_days
- **Rationale**: Enables efficient database queries for pending reminders, supports background job scheduling

### 8. Contact Flexibility
- **Decision**: Support both email and phone for invitations
- **Rationale**: Accommodates different user preferences, enables SMS fallback, increases delivery success rate

## Error Handling

### Common Error Scenarios

**Scenario 1: Invalid Event Date**
- Condition: event_date is in the past
- Response: 400 Bad Request with message "Event date must be in the future"
- Recovery: User corrects date and resubmits

**Scenario 2: Unauthorized Event Access**
- Condition: User attempts to modify event they don't own
- Response: 403 Forbidden with message "Only event host can perform this action"
- Recovery: User navigates to their own events

**Scenario 3: Invitation Send Failure**
- Condition: Email/SMS service unavailable
- Response: 500 Internal Server Error with retry information
- Recovery: System retries automatically, user can manually resend

**Scenario 4: Duplicate RSVP**
- Condition: Guest attempts to submit RSVP twice
- Response: 409 Conflict with message "RSVP already submitted for this invitation"
- Recovery: User can update existing RSVP instead

**Scenario 5: Invalid Template**
- Condition: Selected template doesn't exist or user lacks access
- Response: 404 Not Found or 403 Forbidden
- Recovery: User selects different template

## Testing Strategy

### Unit Testing Approach

- Test each service method in isolation
- Mock database and external services
- Validate input validation and business logic
- Target: 80%+ code coverage

### Property-Based Testing Approach

**Property Test Library**: fast-check (for TypeScript/JavaScript) or Hypothesis (for Python)

Key properties to test:
- Event creation always produces valid event_id
- RSVP responses are idempotent (submitting same response twice produces same result)
- Invitation status transitions follow valid workflow
- Reminder scheduling always produces future timestamps
- Bulk invitation sending maintains consistency

### Integration Testing Approach

- Test complete workflows (create event → send invitations → receive RSVP)
- Use test database with seed data
- Verify API contracts between Flutter and FastAPI
- Test error scenarios and recovery paths

## Performance Considerations

### Database Optimization

- Indexes on frequently queried columns (event_id, sender_id, status, scheduled_at)
- Pagination for list endpoints (default limit: 20, max: 100)
- Connection pooling with SQLAlchemy

### API Optimization

- Response caching for templates (24-hour TTL)
- Bulk operations for invitation sending (batch processing)
- Asynchronous task queue for reminders and email/SMS sending

### Mobile Optimization

- Minimize payload sizes in API responses
- Support offline-first architecture with local caching
- Implement request debouncing for real-time updates

## Security Considerations

### Authentication & Authorization

- JWT tokens with 1-hour expiration
- Refresh token rotation for extended sessions
- Role-based access control (host vs guest)
- OTP verification for phone numbers

### Data Protection

- Password hashing with bcrypt (cost factor: 12)
- HTTPS/TLS for all API communications
- Input validation and sanitization
- SQL injection prevention via ORM

### Privacy & Compliance

- GDPR-compliant user data deletion
- Audit logging for sensitive operations
- Rate limiting on authentication endpoints
- Secure storage of sensitive data (tokens, passwords)

## Dependencies

### Backend (FastAPI)

- fastapi: Web framework
- sqlalchemy: ORM
- pydantic: Data validation
- python-jose: JWT handling
- passlib: Password hashing
- python-multipart: Form data handling
- email-validator: Email validation
- twilio: SMS service (optional)
- celery: Task queue for async operations (optional)
- redis: Caching and task broker (optional)

### Frontend (Flutter)

- flutter_secure_storage: Secure token storage
- http: HTTP client
- provider: State management
- intl: Internationalization
- flutter_local_notifications: Local notifications
- share_plus: Share invitation links
- url_launcher: Open invitation links

### External Services

- Email service (SendGrid, AWS SES, or similar)
- SMS service (Twilio, AWS SNS, or similar)
- Optional: Push notification service
