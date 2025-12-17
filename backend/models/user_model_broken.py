"""
User model for authentication and basic user information.
"""
from datetime import datetime
from typing import Optional
from pydantic import BaseModel, EmailStr, Field
from enum import Enum


class UserRole(str, Enum):
    """User roles for authorization."""
    USER = "user"
    PREMIUM = "premium"
    ADMIN = "admin"


class UserStatus(str, Enum):
    """User account status."""
    ACTIVE = "active"
    INACTIVE = "inactive"
    SUSPENDED = "suspended"


class UserModel(BaseModel):
    """User model for Firebase Authentication integration."""
    
    uid: str = Field(..., description="Firebase Auth UID")
    email: EmailStr = Field(..., description="User email address")
    display_name: Optional[str] = Field(None, description="User display name")
    phone_number: Optional[str] = Field(None, description="User phone number")
    photo_url: Optional[str] = Field(None, description="User profile photo URL")
    
    # App-specific fields
    role: UserRole = Field(default=UserRole.USER, description="User role")
    status: UserStatus = Field(default=UserStatus.ACTIVE, description="Account status")
    email_verified: bool = Field(default=False, description="Email verification status")
    
    # Timestamps
    created_at: datetime = Field(default_factory=datetime.utcnow, description="Account creation timestamp")
    updated_at: datetime = Field(default_factory=datetime.utcnow, description="Last update timestamp")
    last_login_at: Optional[datetime] = Field(None, description="Last login timestamp")
    
    # Privacy and preferences
    privacy_settings: dict = Field(default_factory=dict, description="User privacy preferences")
    notification_preferences: dict = Field(default_factory=dict, description="Notification settings")


class UserCreateModel(BaseModel):class UserCreateModel(BaseModel):
    """Model for creating new users."""
    
    email: EmailStr
    display_name: str
    phone_number: Optional[str] = None
    role: UserRole = UserRole.USER
    

            "example": {
                "email": "newuser@example.com",
                "display_name": "New User",
                "phone_number": "+1234567890"
            }
        }


class UserUpdateModel(BaseModel):
    """Model for updating user information."""
    
    display_name: Optional[str] = None
    phone_number: Optional[str] = None
    photo_url: Optional[str] = None
    privacy_settings: Optional[dict] = None
    notification_preferences: Optional[dict] = None
    updated_at: datetime = Field(default_factory=datetime.utcnow)
