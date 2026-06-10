import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from app.main import app
from app.db.base import Base
from app.db.session import get_db
from app.models.user import User
from app.services.auth_service import (
    register_user,
    login_user,
    request_otp,
    verify_otp,
    refresh_access_token,
)
from app.core.security import hash_password, verify_password, create_access_token, create_refresh_token


# Test database setup
SQLALCHEMY_DATABASE_URL = "sqlite:///./test.db"
engine = create_engine(
    SQLALCHEMY_DATABASE_URL, connect_args={"check_same_thread": False}
)
TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)


def override_get_db():
    try:
        db = TestingSessionLocal()
        yield db
    finally:
        db.close()


Base.metadata.create_all(bind=engine)
app.dependency_overrides[get_db] = override_get_db

client = TestClient(app)


@pytest.fixture(autouse=True)
def cleanup_db():
    """Clean up database before each test"""
    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)
    yield


class TestUserRegistration:
    """Test user registration endpoint"""

    def test_register_user_success(self):
        """Test successful user registration"""
        response = client.post(
            "/api/v1/auth/register",
            json={
                "name": "John Doe",
                "email": "john@example.com",
                "phone": "+1234567890",
                "password": "SecurePass123!",
            },
        )
        assert response.status_code == 201
        data = response.json()
        assert data["user"]["email"] == "john@example.com"
        assert data["user"]["name"] == "John Doe"
        assert "access_token" in data
        assert "refresh_token" in data
        assert data["token_type"] == "bearer"

    def test_register_duplicate_email(self):
        """Test registration with duplicate email"""
        # Register first user
        client.post(
            "/api/v1/auth/register",
            json={
                "name": "John Doe",
                "email": "john@example.com",
                "phone": "+1234567890",
                "password": "SecurePass123!",
            },
        )

        # Try to register with same email
        response = client.post(
            "/api/v1/auth/register",
            json={
                "name": "Jane Doe",
                "email": "john@example.com",
                "phone": "+0987654321",
                "password": "SecurePass456!",
            },
        )
        assert response.status_code == 400
        assert "already registered" in response.json()["detail"]

    def test_register_weak_password(self):
        """Test registration with weak password"""
        response = client.post(
            "/api/v1/auth/register",
            json={
                "name": "John Doe",
                "email": "john@example.com",
                "phone": "+1234567890",
                "password": "weak",
            },
        )
        assert response.status_code == 422  # Validation error

    def test_register_invalid_email(self):
        """Test registration with invalid email"""
        response = client.post(
            "/api/v1/auth/register",
            json={
                "name": "John Doe",
                "email": "invalid-email",
                "phone": "+1234567890",
                "password": "SecurePass123!",
            },
        )
        assert response.status_code == 422

    def test_register_missing_fields(self):
        """Test registration with missing fields"""
        response = client.post(
            "/api/v1/auth/register",
            json={
                "name": "John Doe",
                "email": "john@example.com",
            },
        )
        assert response.status_code == 422


class TestUserLogin:
    """Test user login endpoint"""

    @pytest.fixture
    def registered_user(self):
        """Create a registered user for testing"""
        client.post(
            "/api/v1/auth/register",
            json={
                "name": "John Doe",
                "email": "john@example.com",
                "phone": "+1234567890",
                "password": "SecurePass123!",
            },
        )

    def test_login_success(self, registered_user):
        """Test successful login"""
        response = client.post(
            "/api/v1/auth/login",
            json={
                "email": "john@example.com",
                "password": "SecurePass123!",
            },
        )
        assert response.status_code == 200
        data = response.json()
        assert "access_token" in data
        assert "refresh_token" in data
        assert data["user"]["email"] == "john@example.com"

    def test_login_invalid_email(self, registered_user):
        """Test login with invalid email"""
        response = client.post(
            "/api/v1/auth/login",
            json={
                "email": "wrong@example.com",
                "password": "SecurePass123!",
            },
        )
        assert response.status_code == 401

    def test_login_invalid_password(self, registered_user):
        """Test login with invalid password"""
        response = client.post(
            "/api/v1/auth/login",
            json={
                "email": "john@example.com",
                "password": "WrongPassword123!",
            },
        )
        assert response.status_code == 401

    def test_login_missing_fields(self):
        """Test login with missing fields"""
        response = client.post(
            "/api/v1/auth/login",
            json={
                "email": "john@example.com",
            },
        )
        assert response.status_code == 422


class TestTokenRefresh:
    """Test token refresh endpoint"""

    @pytest.fixture
    def registered_user_tokens(self):
        """Create a registered user and get tokens"""
        response = client.post(
            "/api/v1/auth/register",
            json={
                "name": "John Doe",
                "email": "john@example.com",
                "phone": "+1234567890",
                "password": "SecurePass123!",
            },
        )
        return response.json()

    def test_refresh_token_success(self, registered_user_tokens):
        """Test successful token refresh"""
        refresh_token = registered_user_tokens["refresh_token"]
        response = client.post(
            "/api/v1/auth/refresh",
            json={"refresh_token": refresh_token},
        )
        assert response.status_code == 200
        data = response.json()
        assert "access_token" in data
        assert data["token_type"] == "bearer"

    def test_refresh_invalid_token(self):
        """Test refresh with invalid token"""
        response = client.post(
            "/api/v1/auth/refresh",
            json={"refresh_token": "invalid_token"},
        )
        assert response.status_code == 401

    def test_refresh_missing_token(self):
        """Test refresh with missing token"""
        response = client.post(
            "/api/v1/auth/refresh",
            json={},
        )
        assert response.status_code == 422


class TestOTPVerification:
    """Test OTP verification endpoint"""

    def test_verify_otp_success(self):
        """Test successful OTP verification"""
        # Request OTP first
        db = TestingSessionLocal()
        otp_code = request_otp(db, "+1234567890")
        db.close()

        # Verify OTP
        response = client.post(
            "/api/v1/auth/verify-otp",
            json={
                "phone": "+1234567890",
                "otp": otp_code,
            },
        )
        assert response.status_code == 200
        data = response.json()
        assert data["is_verified"] is True

    def test_verify_otp_invalid(self):
        """Test OTP verification with invalid code"""
        response = client.post(
            "/api/v1/auth/verify-otp",
            json={
                "phone": "+1234567890",
                "otp": "000000",
            },
        )
        assert response.status_code == 400

    def test_verify_otp_missing_fields(self):
        """Test OTP verification with missing fields"""
        response = client.post(
            "/api/v1/auth/verify-otp",
            json={
                "phone": "+1234567890",
            },
        )
        assert response.status_code == 422


class TestLogout:
    """Test logout endpoint"""

    @pytest.fixture
    def user_token(self):
        """Get user token"""
        response = client.post(
            "/api/v1/auth/register",
            json={
                "name": "John Doe",
                "email": "john@example.com",
                "phone": "+1234567890",
                "password": "SecurePass123!",
            },
        )
        return response.json()["access_token"]

    def test_logout_success(self, user_token):
        """Test successful logout"""
        response = client.post(
            "/api/v1/auth/logout",
            headers={"Authorization": f"Bearer {user_token}"},
        )
        assert response.status_code == 200
        assert response.json()["message"] == "Logged out successfully"

    def test_logout_without_token(self):
        """Test logout without token"""
        response = client.post("/api/v1/auth/logout")
        assert response.status_code == 403


class TestPasswordHashing:
    """Test password hashing and verification"""

    def test_hash_password(self):
        """Test password hashing"""
        password = "SecurePass123!"
        hashed = hash_password(password)
        assert hashed != password
        assert len(hashed) > 0

    def test_verify_password_correct(self):
        """Test password verification with correct password"""
        password = "SecurePass123!"
        hashed = hash_password(password)
        assert verify_password(password, hashed) is True

    def test_verify_password_incorrect(self):
        """Test password verification with incorrect password"""
        password = "SecurePass123!"
        hashed = hash_password(password)
        assert verify_password("WrongPassword123!", hashed) is False


class TestServiceFunctions:
    """Test auth service functions directly"""

    def test_register_user_service(self):
        """Test register_user service function"""
        db = TestingSessionLocal()
        user = register_user(
            db,
            "John Doe",
            "john@example.com",
            "+1234567890",
            "SecurePass123!",
        )
        assert user.name == "John Doe"
        assert user.email == "john@example.com"
        assert user.phone == "+1234567890"
        assert user.is_verified is False
        db.close()

    def test_register_user_duplicate_email(self):
        """Test register_user with duplicate email"""
        db = TestingSessionLocal()
        register_user(
            db,
            "John Doe",
            "john@example.com",
            "+1234567890",
            "SecurePass123!",
        )

        with pytest.raises(ValueError, match="Email already registered"):
            register_user(
                db,
                "Jane Doe",
                "john@example.com",
                "+0987654321",
                "SecurePass456!",
            )
        db.close()

    def test_login_user_service(self):
        """Test login_user service function"""
        db = TestingSessionLocal()
        register_user(
            db,
            "John Doe",
            "john@example.com",
            "+1234567890",
            "SecurePass123!",
        )

        result = login_user(db, "john@example.com", "SecurePass123!")
        assert "access_token" in result
        assert "refresh_token" in result
        assert result["user"].email == "john@example.com"
        db.close()

    def test_login_user_invalid_credentials(self):
        """Test login_user with invalid credentials"""
        db = TestingSessionLocal()
        register_user(
            db,
            "John Doe",
            "john@example.com",
            "+1234567890",
            "SecurePass123!",
        )

        with pytest.raises(ValueError, match="Invalid email or password"):
            login_user(db, "john@example.com", "WrongPassword123!")
        db.close()

    def test_refresh_access_token_service(self):
        """Test refresh_access_token service function"""
        db = TestingSessionLocal()
        user = register_user(
            db,
            "John Doe",
            "john@example.com",
            "+1234567890",
            "SecurePass123!",
        )

        refresh_token = create_refresh_token({"user_id": user.user_id})
        new_access_token = refresh_access_token(db, refresh_token)
        assert new_access_token is not None
        db.close()

    def test_refresh_access_token_invalid(self):
        """Test refresh_access_token with invalid token"""
        db = TestingSessionLocal()
        with pytest.raises(ValueError, match="Invalid or expired refresh token"):
            refresh_access_token(db, "invalid_token")
        db.close()
