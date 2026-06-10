from datetime import datetime
from pydantic import BaseModel, Field, EmailStr, field_validator, ConfigDict


class UserRegister(BaseModel):
    name: str = Field(..., min_length=1, max_length=100)
    email: EmailStr
    phone: str = Field(..., min_length=10, max_length=20)
    password: str = Field(..., min_length=8)

    @field_validator('password')
    @classmethod
    def validate_password_strength(cls, v):
        """Validate password meets security requirements"""
        if not any(c.isupper() for c in v):
            raise ValueError('Password must contain at least one uppercase letter')
        if not any(c.isdigit() for c in v):
            raise ValueError('Password must contain at least one digit')
        if not any(c in '!@#$%^&*()_+-=[]{}|;:,.<>?' for c in v):
            raise ValueError('Password must contain at least one special character')
        return v


class UserResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    
    user_id: str
    name: str
    email: str
    phone: str
    is_verified: bool
    preferred_currency: str = "USD"
    created_at: datetime


class LoginRequest(BaseModel):
    email: EmailStr
    password: str


class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    user: UserResponse


class AccessTokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"


class RefreshTokenRequest(BaseModel):
    refresh_token: str


class VerifyOTPRequest(BaseModel):
    phone: str = Field(..., json_schema_extra={"example": "+1234567890"})
    otp: str = Field(..., min_length=6, max_length=6)


class VerifyOTPResponse(BaseModel):
    is_verified: bool
    message: str


class LogoutResponse(BaseModel):
    message: str


class RequestOTP(BaseModel):
    mobile_number: str


class SignupRequest(BaseModel):
    phone: str = Field(..., json_schema_extra={"example": "+1234567890"})


class SignupResponse(BaseModel):
    message: str


class tokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"


class OtpMeta(BaseModel):
    expires_at: datetime
    attempts_left: int


class Token(BaseModel):
    access_token: str
    token_type: str = "bearer"


class RequestOTPSchema(BaseModel):
    phone: str = Field(..., min_length=10, max_length=20, json_schema_extra={"example": "+1234567890"})


class VerifyOTPLoginRequest(BaseModel):
    phone: str = Field(..., min_length=10, max_length=20)
    otp: str = Field(..., min_length=6, max_length=6)


class OTPLoginResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    user: UserResponse
