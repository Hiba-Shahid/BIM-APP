# Authentication System Documentation

## Overview

This comprehensive authentication system provides secure user registration, login, and session management with enterprise-level security features.

## 🔐 Authentication Endpoints

### 1. POST /auth/register
Register a new user account.

**Request:**
```json
{
  "email": "user@example.com",
  "password": "SecurePassword123!",
  "first_name": "John",
  "last_name": "Doe",
  "terms_accepted": true,
  "newsletter_consent": false,
  "date_of_birth": "1990-01-01",
  "phone": "+1234567890"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Registration successful. Please check your email for verification.",
  "user": {
    "uid": "firebase-uid",
    "email": "user@example.com",
    "display_name": "John Doe",
    "email_verified": false
  },
  "tokens": {
    "access_token": "eyJ...",
    "refresh_token": "eyJ...",
    "expires_in": 3600
  },
  "correlation_id": "uuid"
}
```

### 2. POST /auth/login
Authenticate user credentials.

**Request:**
```json
{
  "email": "user@example.com",
  "password": "SecurePassword123!"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Login successful",
  "user": {
    "uid": "firebase-uid",
    "email": "user@example.com",
    "display_name": "John Doe",
    "email_verified": true
  },
  "tokens": {
    "access_token": "eyJ...",
    "refresh_token": "eyJ...",
    "expires_in": 3600
  },
  "correlation_id": "uuid"
}
```

### 3. POST /auth/refresh
Refresh access token using refresh token.

**Request:**
```json
{
  "refresh_token": "eyJ..."
}
```

**Response:**
```json
{
  "success": true,
  "message": "Token refreshed successfully",
  "tokens": {
    "access_token": "eyJ...",
    "refresh_token": "eyJ...",
    "expires_in": 3600
  },
  "correlation_id": "uuid"
}
```

### 4. POST /auth/forgot-password
Request password reset email.

**Request:**
```json
{
  "email": "user@example.com"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Password reset link has been sent to your email.",
  "correlation_id": "uuid"
}
```

### 5. POST /auth/reset-password
Reset password using reset token.

**Request:**
```json
{
  "token": "reset-token",
  "new_password": "NewSecurePassword123!"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Password has been reset successfully. Please log in with your new password.",
  "correlation_id": "uuid"
}
```

### 6. POST /auth/verify-email
Verify email address using verification token.

**Request:**
```json
{
  "token": "verification-token"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Email verified successfully!",
  "correlation_id": "uuid"
}
```

### 7. POST /auth/resend-verification
Resend email verification.

**Request:**
```json
{
  "email": "user@example.com"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Verification email sent. Please check your email.",
  "correlation_id": "uuid"
}
```

### 8. POST /auth/logout
Logout user and blacklist tokens.

**Request:**
```json
{
  "refresh_token": "eyJ...",
  "logout_all_devices": false
}
```

**Response:**
```json
{
  "success": true,
  "message": "Logged out successfully",
  "correlation_id": "uuid"
}
```

## 🔧 System Features

### Security Features
- **Rate Limiting**: Prevents brute force attacks with configurable limits
- **JWT Tokens**: Secure access and refresh token system with blacklisting
- **Password Hashing**: Firebase Auth handles secure password storage
- **Email Verification**: Required email verification for new accounts
- **Token Rotation**: Optional refresh token rotation for enhanced security

### Rate Limits
- **Login**: 5 attempts per 15 minutes per email
- **Password Reset**: 3 attempts per hour per email  
- **Email Verification**: 3 attempts per hour per email

### Email Templates
Professional HTML email templates for:
- Email verification
- Password reset
- Welcome messages
- Security notifications

### Token Management
- **Access Tokens**: Short-lived (1 hour), for API access
- **Refresh Tokens**: Long-lived (30 days), for token renewal
- **Blacklisting**: Immediate token invalidation on logout
- **Cleanup**: Automatic removal of expired tokens

## 🏗️ Architecture

### Services
- **UserService**: User management and Firebase Auth integration
- **TokenService**: JWT token generation, validation, and blacklisting
- **EmailService**: Multi-provider email delivery with templates
- **RateLimitService**: Rate limiting and abuse prevention

### Models
- **Request Models**: Pydantic validation for all inputs
- **Response Models**: Standardized API responses
- **User Models**: User data structure and validation

### Middleware & Utils
- **Authentication Middleware**: JWT token validation
- **Logging Middleware**: Structured logging with correlation IDs
- **Error Handling**: Comprehensive exception management
- **Background Tasks**: Automated cleanup and maintenance

## 🚀 Getting Started

### 1. Environment Setup
```bash
# Required environment variables
FIREBASE_PROJECT_ID=your-project-id
FIREBASE_PRIVATE_KEY=your-private-key
FIREBASE_CLIENT_EMAIL=your-client-email

# JWT Configuration
JWT_SECRET_KEY=your-secret-key
JWT_ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=60
REFRESH_TOKEN_EXPIRE_DAYS=30

# Email Configuration
EMAIL_PROVIDER=smtp  # or sendgrid
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USERNAME=your-email
SMTP_PASSWORD=your-password
FROM_EMAIL=noreply@yourapp.com

# Application Settings
FRONTEND_URL=http://localhost:3000
```

### 2. Run Tests
```bash
python backend/test_auth.py
```

### 3. Start Server
```bash
uvicorn backend.main:app --reload
```

### 4. Access Documentation
- **Interactive API Docs**: http://localhost:8000/docs
- **ReDoc**: http://localhost:8000/redoc

## 🔍 Monitoring & Logging

### Structured Logging
All operations include:
- Correlation IDs for request tracking
- User IDs for user-specific events
- Timestamps and log levels
- Error details and stack traces

### Background Tasks
Automatic cleanup processes:
- **Token Cleanup**: Removes expired blacklisted tokens (hourly)
- **Rate Limit Cleanup**: Removes expired rate limit entries (30 min)

### Health Checks
- **GET /health**: System health and Firebase connectivity
- **GET /**: API information and endpoint listing

## 🛡️ Security Best Practices

1. **Use HTTPS in production**
2. **Configure CORS properly**
3. **Set secure environment variables**
4. **Monitor rate limiting logs**
5. **Regular token rotation**
6. **Email verification required**
7. **Strong password policies**
8. **Security notification emails**

## 🐛 Troubleshooting

### Common Issues
1. **Firebase Setup**: Ensure Firebase credentials are correctly configured
2. **Email Delivery**: Check SMTP/SendGrid settings for email functionality
3. **Rate Limiting**: Monitor logs for excessive rate limit hits
4. **Token Issues**: Verify JWT secret key and algorithm settings

### Error Codes
- **400**: Validation errors, invalid input
- **401**: Authentication errors, invalid tokens
- **403**: Authorization errors, insufficient permissions
- **429**: Rate limit exceeded
- **500**: Server errors, service failures

This authentication system provides a robust foundation for user management with enterprise-level security features and comprehensive error handling.