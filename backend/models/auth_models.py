"""
Authentication Request/Response Models

Pydantic models for authentication endpoints including registration,
login, password reset, email verification, and token management.
"""

import re
from datetime import datetime
from typing import Optional, Dict, Any
from pydantic import BaseModel, Field, EmailStr, validator, model_validator
from enum import Enum


class AuthResponse(BaseModel):
    """Standardized authentication response format."""
    success: bool = Field(..., description="Whether the operation was successful")
    message: str = Field(..., description="Response message")
    user: Optional[Dict[str, Any]] = Field(None, description="User data")
    tokens: Optional[Dict[str, Any]] = Field(None, description="Authentication tokens")
    correlation_id: Optional[str] = Field(None, description="Request correlation ID")
    error: Optional[Dict[str, Any]] = Field(None, description="Error details")


class TokenResponse(BaseModel):
    """Token pair response for authentication."""
    access_token: str = Field(..., description="JWT access token")
    refresh_token: str = Field(..., description="JWT refresh token")
    token_type: str = Field(default="bearer", description="Token type")
    expires_in: int = Field(..., description="Access token expiry in seconds")


class UserResponse(BaseModel):
    """User data response (excludes sensitive information)."""
    user_id: str = Field(..., description="User ID")
    email: str = Field(..., description="User email")
    full_name: str = Field(..., description="Full name")
    phone: Optional[str] = Field(None, description="Phone number")
    email_verified: bool = Field(..., description="Email verification status")
    created_at: datetime = Field(..., description="Account creation timestamp")
    last_login: Optional[datetime] = Field(None, description="Last login timestamp")
    profile_exists: bool = Field(default=False, description="Whether user has created profile")


class RegisterRequest(BaseModel):
    """User registration request validation."""
    
    email: EmailStr = Field(..., description="Valid email address")
    password: str = Field(
        ..., 
        min_length=8, 
        max_length=128,
        description="Password with complexity requirements"
    )
    # Support both full_name and first_name+last_name
    full_name: Optional[str] = Field(
        None, 
        min_length=2, 
        max_length=100,
        description="User's full name"
    )
    first_name: Optional[str] = Field(
        None,
        min_length=1,
        max_length=50,
        description="User's first name"
    )
    last_name: Optional[str] = Field(
        None,
        min_length=1,
        max_length=50, 
        description="User's last name"
    )
    phone: Optional[str] = Field(
        None, 
        min_length=10, 
        max_length=20,
        description="Optional phone number"
    )
    terms_accepted: bool = Field(
        ..., 
        description="Terms and conditions acceptance"
    )
    
    @validator('password')
    def validate_password_complexity(cls, v):
        """Validate password meets complexity requirements."""
        if not re.search(r"[A-Z]", v):
            raise ValueError('Password must contain at least one uppercase letter')
        if not re.search(r"[a-z]", v):
            raise ValueError('Password must contain at least one lowercase letter')
        if not re.search(r"\d", v):
            raise ValueError('Password must contain at least one number')
        return v
    
    @model_validator(mode='after')
    def validate_and_compute_full_name(self):
        """Validate or compute full_name from first_name and last_name."""
        full_name = self.full_name
        first_name = self.first_name
        last_name = self.last_name
        
        if full_name:  # full_name provided
            if not re.match(r"^[a-zA-Z\s'-]+$", full_name.strip()):
                raise ValueError('Full name can only contain letters, spaces, apostrophes, and hyphens')
            self.full_name = full_name.strip()
        elif first_name:  # first_name provided, compute full_name
            if not re.match(r"^[a-zA-Z\s'-]+$", first_name.strip()):
                raise ValueError('First name can only contain letters, spaces, apostrophes, and hyphens')
            computed_name = first_name.strip()
            if last_name and last_name.strip():
                if not re.match(r"^[a-zA-Z\s'-]+$", last_name.strip()):
                    raise ValueError('Last name can only contain letters, spaces, apostrophes, and hyphens')
                computed_name += ' ' + last_name.strip()
            self.full_name = computed_name
        else:
            raise ValueError('Either full_name or first_name must be provided')
        
        return self
    
    @validator('phone')
    def validate_phone(cls, v):
        """Validate phone number format."""
        if v is None:
            return v
        
        # Remove common formatting characters
        phone_clean = re.sub(r'[\s\-\(\)\+]', '', v)
        
        # Check if it's all digits and reasonable length
        if not re.match(r'^\d{10,15}$', phone_clean):
            raise ValueError('Phone number must be 10-15 digits')
        
        return phone_clean
    
    @validator('terms_accepted')
    def validate_terms_acceptance(cls, v):
        """Ensure terms are accepted."""
        if not v:
            raise ValueError('Terms and conditions must be accepted')
        return v
    

class LoginRequest(BaseModel):
    """User login request validation."""
    
    email: EmailStr = Field(..., description="User email address")
    password: str = Field(..., description="User password")
    remember_me: bool = Field(
        default=False, 
        description="Extend token validity for convenience"
    )
    

class ForgotPasswordRequest(BaseModel):
    """Forgot password request validation."""
    
    email: EmailStr = Field(..., description="Email address for password reset")
    



class ResetPasswordRequest(BaseModel):
    """Password reset request validation."""
    
    reset_token: str = Field(..., description="Password reset token from email")
    new_password: str = Field(
        ..., 
        min_length=8, 
        max_length=128,
        description="New password with complexity requirements"
    )
    confirm_password: str = Field(
        ..., 
        description="Confirmation of new password"
    )
    
    @validator('new_password')
    def validate_password_complexity(cls, v):
        """Validate password meets complexity requirements."""
        if not re.search(r"[A-Z]", v):
            raise ValueError('Password must contain at least one uppercase letter')
        if not re.search(r"[a-z]", v):
            raise ValueError('Password must contain at least one lowercase letter')
        if not re.search(r"\d", v):
            raise ValueError('Password must contain at least one number')
    def passwords_match(cls, v, values):
        """Ensure password confirmation matches."""
        if 'new_password' in values and v != values['new_password']:
            raise ValueError('Passwords do not match')
        return v
    

class VerifyEmailRequest(BaseModel):
    """Email verification request validation."""
    
    verification_token: str = Field(
        ..., 
        description="Email verification token from email link"
    )
    



class RefreshTokenRequest(BaseModel):
    """Token refresh request validation."""
    
    refresh_token: str = Field(..., description="Valid refresh token")
    



class LogoutRequest(BaseModel):
    """Logout request validation."""
    
    refresh_token: Optional[str] = Field(
        None, 
        description="Optional refresh token to invalidate specific session"
    )
    logout_all_devices: bool = Field(
        default=False,
        description="Whether to logout from all devices"
    )
    

class EmailType(str, Enum):
    """Email types for logging and templates."""
    VERIFICATION = "verification"
    PASSWORD_RESET = "password_reset"
    PASSWORD_CHANGED = "password_changed"
    WELCOME = "welcome"
    LOGIN_ALERT = "login_alert"


class ResetStatus(str, Enum):
    """Password reset request status."""
    PENDING = "pending"
    COMPLETED = "completed"
    EXPIRED = "expired"
    REVOKED = "revoked"


class DeviceInfo(BaseModel):
    """Device information for token metadata."""
    user_agent: Optional[str] = Field(None, description="Browser user agent")
    ip_address: Optional[str] = Field(None, description="Client IP address")
    device_type: Optional[str] = Field(None, description="Device type (web, mobile, etc.)")
    platform: Optional[str] = Field(None, description="Platform (iOS, Android, Windows, etc.)")


class RateLimitInfo(BaseModel):
    """Rate limiting information."""
    key: str = Field(..., description="Rate limit key (email, IP, etc.)")
    attempt_count: int = Field(..., description="Number of attempts in window")
    window_start: datetime = Field(..., description="Rate limit window start time")
    last_attempt: datetime = Field(..., description="Last attempt timestamp")
    blocked_until: Optional[datetime] = Field(None, description="Block expiry time")


class AuthErrorCode(str, Enum):
    """Standardized authentication error codes."""
    INVALID_CREDENTIALS = "INVALID_CREDENTIALS"
    EMAIL_NOT_VERIFIED = "EMAIL_NOT_VERIFIED"
    EMAIL_ALREADY_EXISTS = "EMAIL_ALREADY_EXISTS"
    USER_NOT_FOUND = "USER_NOT_FOUND"
    TOKEN_EXPIRED = "TOKEN_EXPIRED"
    TOKEN_INVALID = "TOKEN_INVALID"
    TOKEN_REVOKED = "TOKEN_REVOKED"
    RATE_LIMIT_EXCEEDED = "RATE_LIMIT_EXCEEDED"
    WEAK_PASSWORD = "WEAK_PASSWORD"
    EMAIL_NOT_FOUND = "EMAIL_NOT_FOUND"
    RESET_TOKEN_INVALID = "RESET_TOKEN_INVALID"
    VERIFICATION_TOKEN_INVALID = "VERIFICATION_TOKEN_INVALID"
    TERMS_NOT_ACCEPTED = "TERMS_NOT_ACCEPTED"
    EMAIL_SERVICE_ERROR = "EMAIL_SERVICE_ERROR"


class AuthError(BaseModel):
    """Standardized authentication error response."""
    code: AuthErrorCode = Field(..., description="Error code")
    message: str = Field(..., description="Human-readable error message")
    details: Optional[Dict[str, Any]] = Field(None, description="Additional error details")
    
