from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.gzip import GZipMiddleware
from contextlib import asynccontextmanager
from app.db.init_db import init_db
from app.api.v1.auth import router as auth_router
from app.api.v1.events import router as events_router
from app.api.v1.invitations import router as invitations_router
from app.api.v1.rsvps import router as rsvps_router
from app.api.v1.templates import router as templates_router
from app.api.v1.reminders import router as reminders_router
from app.api.v1.messages import router as messages_router
from app.api.v1.invitation_cards import router as invitation_cards_router
from app.api.v1.groups import router as groups_router


@asynccontextmanager
async def lifespan(app: FastAPI):
    init_db()
    # Clean up any expired OTPs left over from previous sessions
    from app.db.session import SessionLocal
    from app.models.otp import OTP
    from datetime import datetime, timezone
    db = SessionLocal()
    try:
        deleted = db.query(OTP).filter(OTP.expires_at <= datetime.now(timezone.utc)).delete()
        db.commit()
        if deleted:
            print(f"Cleaned up {deleted} expired OTP(s) on startup")
    finally:
        db.close()
    yield


app = FastAPI(
    lifespan=lifespan,
    title="Invitation App API",
    version="0.1.0",
    # Disable docs in production
    docs_url="/docs",
    redoc_url=None,
)

# Gzip compress responses > 1KB — reduces payload size significantly
app.add_middleware(GZipMiddleware, minimum_size=1000)

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth_router, prefix="/api/v1")
app.include_router(events_router, prefix="/api/v1")
app.include_router(invitations_router, prefix="/api/v1")
app.include_router(rsvps_router, prefix="/api/v1")
app.include_router(templates_router, prefix="/api/v1")
app.include_router(reminders_router, prefix="/api/v1")
app.include_router(messages_router, prefix="/api/v1")
app.include_router(invitation_cards_router, prefix="/api/v1")
app.include_router(groups_router, prefix="/api/v1")


@app.get("/")
def root():
    return {"message": "API is running"}


@app.get("/health")
def health_check():
    return {"status": "healthy"}
