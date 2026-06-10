from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from app.db.session import get_db
from app.services.auth_service import (
    register_user,
    login_user,
    request_otp,
    verify_otp,
    verify_otp_login,
    refresh_access_token,
    get_user_by_id,
)
from app.core.dependencies import get_current_user
from app.schemas.auth import (
    UserRegister,
    UserResponse,
    LoginRequest,
    TokenResponse,
    AccessTokenResponse,
    RefreshTokenRequest,
    VerifyOTPRequest,
    VerifyOTPResponse,
    LogoutResponse,
    RequestOTPSchema,
    VerifyOTPLoginRequest,
    OTPLoginResponse,
)

router = APIRouter(prefix="/auth", tags=["auth"])


@router.post("/register", response_model=TokenResponse, status_code=status.HTTP_201_CREATED)
def register(payload: UserRegister, db: Session = Depends(get_db)):
    """
    Register a new user with email and password.
    
    Returns user_id, email, name, and JWT tokens.
    """
    try:
        user = register_user(db, payload.name, payload.email, payload.phone, payload.password)
        
        # Generate tokens
        from app.core.security import create_access_token, create_refresh_token
        access_token = create_access_token({"user_id": user.user_id})
        refresh_token = create_refresh_token({"user_id": user.user_id})
        
        return {
            "access_token": access_token,
            "refresh_token": refresh_token,
            "token_type": "bearer",
            "user": UserResponse.from_orm(user),
        }
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=str(e),
        )


@router.post("/login", response_model=TokenResponse)
def login(payload: LoginRequest, db: Session = Depends(get_db)):
    """
    Login with email and password.
    
    Returns access_token, refresh_token, and user information.
    """
    try:
        result = login_user(db, payload.email, payload.password)
        return {
            "access_token": result["access_token"],
            "refresh_token": result["refresh_token"],
            "token_type": "bearer",
            "user": UserResponse.from_orm(result["user"]),
        }
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=str(e),
        )


@router.post("/verify-otp", response_model=VerifyOTPResponse)
def verify_otp_endpoint(payload: VerifyOTPRequest, db: Session = Depends(get_db)):
    """
    Verify OTP for phone number verification.
    
    Returns is_verified status.
    """
    token = verify_otp(db, payload.phone, payload.otp)
    
    if not token:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid or expired OTP",
        )
    
    return {
        "is_verified": True,
        "message": "Phone number verified successfully",
    }


@router.post("/refresh", response_model=AccessTokenResponse)
def refresh_token(payload: RefreshTokenRequest, db: Session = Depends(get_db)):
    """
    Refresh access token using refresh token.
    
    Returns new access_token.
    """
    try:
        access_token = refresh_access_token(db, payload.refresh_token)
        return {
            "access_token": access_token,
            "token_type": "bearer",
        }
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=str(e),
        )


@router.post("/logout", response_model=LogoutResponse)
def logout(current_user: str = Depends(get_current_user)):
    """
    Logout user (invalidate token on client side).
    
    Returns success message.
    """
    return {
        "message": "Logged out successfully",
    }


@router.get("/profile", response_model=UserResponse)
def get_profile(current_user: str = Depends(get_current_user), db: Session = Depends(get_db)):
    """Get current user profile."""
    user = get_user_by_id(db, current_user)
    if not user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")
    return UserResponse.from_orm(user)


@router.put("/profile/currency", response_model=UserResponse)
def update_currency(
    currency: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Update user's preferred currency (e.g. USD, INR, EUR, GBP)."""
    valid_currencies = ["USD", "INR", "EUR", "GBP", "AED", "SGD", "AUD", "CAD"]
    currency = currency.upper()
    if currency not in valid_currencies:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Invalid currency. Supported: {', '.join(valid_currencies)}"
        )
    user = get_user_by_id(db, current_user)
    if not user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")
    user.preferred_currency = currency
    db.commit()
    db.refresh(user)
    return UserResponse.from_orm(user)


@router.put("/profile/name", response_model=UserResponse)
def update_name(
    name: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Update user's display name (used after first OTP login)."""
    if not name or len(name.strip()) < 1:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Name cannot be empty")
    user = get_user_by_id(db, current_user)
    if not user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")
    user.name = name.strip()
    db.commit()
    db.refresh(user)
    return UserResponse.from_orm(user)



@router.post("/request-otp", status_code=status.HTTP_200_OK)
def request_otp_endpoint(payload: RequestOTPSchema, db: Session = Depends(get_db)):
    """
    Request OTP for phone number.
    
    Generates and sends OTP to the provided phone number.
    OTP is valid for 5 minutes.
    """
    try:
        otp_code = request_otp(db, payload.phone)
        return {
            "message": "OTP sent successfully",
            "otp_code": otp_code,  # In production, remove this from response
            "expires_in_minutes": 5,
        }
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=str(e),
        )


@router.post("/login-with-otp", response_model=OTPLoginResponse)
def login_with_otp(payload: VerifyOTPLoginRequest, db: Session = Depends(get_db)):
    """
    Login using phone number and OTP.
    
    Verifies the OTP and returns access_token, refresh_token, and user information.
    """
    try:
        result = verify_otp_login(db, payload.phone, payload.otp)
        return {
            "access_token": result["access_token"],
            "refresh_token": result["refresh_token"],
            "token_type": "bearer",
            "user": UserResponse.from_orm(result["user"]),
        }
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=str(e),
        )
