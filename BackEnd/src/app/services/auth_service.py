import random
from datetime import datetime, timedelta, timezone
from app.core.security import (
    create_access_token,
    create_refresh_token,
    hash_password,
    verify_password,
    verify_token,
)
from app.models.otp import OTP
from app.models.user import User
from sqlalchemy.orm import Session
from sqlalchemy.exc import IntegrityError


def generate_otp():
    """Generate a 6-digit OTP code"""
    return str(random.randint(100000, 999999))


def register_user(db: Session, name: str, email: str, phone: str, password: str):
    """Register a new user with email and password"""
    # Check if email already exists
    existing_user = db.query(User).filter(User.email == email).first()
    if existing_user:
        raise ValueError("Email already registered")

    # Hash password
    password_hash = hash_password(password)

    # Create new user
    user = User(
        name=name,
        email=email,
        phone=phone,
        password_hash=password_hash,
        is_verified=False,
    )

    try:
        db.add(user)
        db.commit()
        db.refresh(user)
        return user
    except IntegrityError:
        db.rollback()
        raise ValueError("Email already registered")


def login_user(db: Session, email: str, password: str):
    """Authenticate user and return tokens"""
    user = db.query(User).filter(User.email == email).first()

    if not user or not verify_password(password, user.password_hash):
        raise ValueError("Invalid email or password")

    # Create tokens
    access_token = create_access_token({"user_id": user.user_id})
    refresh_token = create_refresh_token({"user_id": user.user_id})

    return {
        "access_token": access_token,
        "refresh_token": refresh_token,
        "user": user,
    }


def request_otp(db: Session, phone: str) -> str:
    """Generate and store OTP for phone verification.
    Deletes all previous OTPs for this phone before creating a new one.
    """
    # Delete ALL existing OTPs for this phone number (expired or not)
    db.query(OTP).filter(OTP.phone == phone).delete()

    otp_code = generate_otp()
    otp = OTP(
        phone=phone,
        otp_code=otp_code,
        expires_at=datetime.now(timezone.utc) + timedelta(minutes=5),
    )
    db.add(otp)
    db.commit()
    # In production, this would send via SMS service
    print(f"Sending OTP {otp_code} to phone number {phone}")
    return otp_code


def verify_otp(db: Session, phone: str, otp_code: str):
    """Verify OTP and return token.
    On success: deletes ALL OTPs for this phone.
    """
    otp_record = (
        db.query(OTP)
        .filter(
            OTP.phone == phone,
            OTP.otp_code == otp_code,
            OTP.expires_at > datetime.now(timezone.utc),
        )
        .first()
    )

    if not otp_record:
        return None

    user = db.query(User).filter(User.phone == phone).first()
    if not user:
        user = User(phone=phone, name="", email="", password_hash="")
        db.add(user)

    # Delete ALL OTPs for this phone (valid, expired, previous requests)
    db.query(OTP).filter(OTP.phone == phone).delete()
    db.commit()
    db.refresh(user)

    token = create_access_token({"user_id": user.user_id})
    return token


def refresh_access_token(db: Session, refresh_token: str):
    """Generate new access token from refresh token"""
    payload = verify_token(refresh_token)

    if not payload or payload.get("type") != "refresh":
        raise ValueError("Invalid or expired refresh token")

    user_id = payload.get("user_id")
    user = db.query(User).filter(User.user_id == user_id).first()

    if not user:
        raise ValueError("User not found")

    new_access_token = create_access_token({"user_id": user.user_id})
    return new_access_token


def get_user_by_id(db: Session, user_id: str):
    """Get user by ID"""
    return db.query(User).filter(User.user_id == user_id).first()


def verify_otp_login(db: Session, phone: str, otp_code: str):
    """Verify OTP for login and return tokens.
    On success: deletes ALL OTPs for this phone.
    """
    otp_record = (
        db.query(OTP)
        .filter(
            OTP.phone == phone,
            OTP.otp_code == otp_code,
            OTP.expires_at > datetime.now(timezone.utc),
        )
        .first()
    )

    if not otp_record:
        raise ValueError("Invalid or expired OTP")

    user = db.query(User).filter(User.phone == phone).first()
    if not user:
        # Auto-create user on first OTP login (name will be updated after)
        user = User(phone=phone, name="", email=f"{phone}@placeholder.app", password_hash="")
        db.add(user)

    # Delete ALL OTPs for this phone (valid, expired, previous requests)
    db.query(OTP).filter(OTP.phone == phone).delete()
    db.commit()
    db.refresh(user)

    access_token = create_access_token({"user_id": user.user_id})
    refresh_token = create_refresh_token({"user_id": user.user_id})

    return {
        "access_token": access_token,
        "refresh_token": refresh_token,
        "user": user,
    }
