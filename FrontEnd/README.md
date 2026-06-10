# Invitation App - Flutter Frontend

A complete Flutter mobile application for the Invitation App with dual authentication (email/password + OTP), user registration, and protected routes.

## Quick Start

### Prerequisites
- Flutter SDK 3.0.0+
- Dart SDK
- Backend API running on `http://localhost:8000`

### Setup

1. **Install Dependencies**
   ```bash
   flutter pub get
   ```

2. **Update API URL** (if needed)
   Edit `lib/services/api_service.dart`:
   ```dart
   static const String baseUrl = 'http://10.0.2.2:8000/api/v1';  // Android emulator
   // OR
   static const String baseUrl = 'http://localhost:8000/api/v1';  // iOS simulator
   ```

3. **Run the App**
   ```bash
   flutter run
   ```

## Features

✅ **Dual Authentication**
- Email & Password Login
- Phone & OTP Login
- User Registration
- Forgot Password

✅ **Security**
- Secure token storage
- Automatic token refresh
- Protected routes
- Password strength validation

✅ **User Experience**
- Splash screen
- Form validation
- Error handling
- Loading states
- Smooth navigation

## Project Structure

```
lib/
├── main.dart                    # App entry point & routing
├── providers/
│   └── auth_provider.dart       # State management
├── services/
│   └── api_service.dart         # API communication
└── screens/
    ├── splash_screen.dart       # Loading screen
    ├── login_screen.dart        # Email/password login
    ├── otp_login_screen.dart    # Phone/OTP login
    ├── register_screen.dart     # User registration
    ├── forgot_password_screen.dart # Password reset
    └── home_screen.dart         # Protected home
```

## Screens

### Splash Screen
- App initialization
- Auth state checking
- Automatic navigation

### Login Screen
- Email and password fields
- Forgot password link
- OTP login option
- Registration link

### OTP Login Screen
- Phone number input
- OTP request with countdown
- OTP verification
- Resend functionality

### Register Screen
- Full name, email, phone, password
- Password strength requirements
- Form validation

### Forgot Password Screen
- Email input
- Reset link sending
- Success confirmation

### Home Screen (Protected)
- User profile display
- Quick action buttons
- Logout functionality

## API Endpoints

```
POST   /api/v1/auth/register
POST   /api/v1/auth/login
POST   /api/v1/auth/request-otp
POST   /api/v1/auth/login-with-otp
POST   /api/v1/auth/refresh
POST   /api/v1/auth/logout
GET    /api/v1/auth/profile
```

## State Management

Uses Provider pattern for:
- Authentication state
- User information
- Loading states
- Error messages

## Running with Backend

### Terminal 1: Backend
```bash
cd ../BackEnd/src
python -m uvicorn app.main:app --reload
```

### Terminal 2: Frontend
```bash
cd FrontEnd
flutter run
```

## Testing

### Test Credentials
- Email: `test@example.com`
- Password: `TestPass123!`
- Phone: `+1234567890`
- OTP: Check backend console

### Test Flow
1. Splash Screen → App initializes
2. Login Screen → Choose login method
3. Email Login → Enter credentials
4. Home Screen → View profile (protected)
5. Logout → Back to login

## Troubleshooting

### Cannot connect to API
- Check backend is running
- Verify API URL in `api_service.dart`
- For emulator, use `10.0.2.2` instead of `localhost`

### Secure storage not working
```bash
flutter clean
flutter pub get
flutter run
```

### Build issues
```bash
flutter clean
flutter pub get
flutter run
```

## Dependencies

- `http: ^1.1.0` - HTTP client
- `provider: ^6.0.0` - State management
- `flutter_secure_storage: ^9.0.0` - Secure token storage
- `email_validator: ^2.1.17` - Email validation
- `intl: ^0.19.0` - Internationalization
- `shared_preferences: ^2.2.0` - Local storage

## Documentation

- **Setup Guide**: `FLUTTER_SETUP_GUIDE.md`
- **API Documentation**: `../BackEnd/src/OTP_AUTHENTICATION_GUIDE.md`
- **Project Structure**: `../PROJECT_STRUCTURE.md`

## Next Steps

1. Test authentication flows
2. Add event management screens
3. Add invitation management
4. Add RSVP functionality
5. Add reminder system

## Production Deployment

### Android
```bash
flutter build apk --release
```

### iOS
```bash
flutter build ios --release
```

## Support

For issues or questions:
1. Check Flutter docs: https://flutter.dev/docs
2. Review API docs: `../BackEnd/src/OTP_AUTHENTICATION_GUIDE.md`
3. Check backend logs

## License

This project is part of the Invitation App system.

---

**Ready to use!** 🚀

Start by running `flutter run` with the backend API running.
