"""
Profile Management Request/Response Models

This module contains Pydantic models for profile management API endpoints,
including validation for profile creation, updates, and responses.
"""

from __future__ import annotations

from datetime import datetime, time
from typing import Optional, List, Dict, Any
from pydantic import BaseModel, Field, field_validator, model_validator, ConfigDict
from enum import Enum

from models.profile_model import DietType, HealthGoal, LocationModel


class TimeSlot(BaseModel):
    """Model for time slot validation (HH:MM format)."""
    start_time: str = Field(..., description="Start time in HH:MM format")
    end_time: str = Field(..., description="End time in HH:MM format")
    
    @field_validator('start_time', 'end_time')
    @classmethod
    def validate_time_format(cls, v):
        """Validate time is in HH:MM format."""
        try:
            time.fromisoformat(v)
            return v
        except ValueError:
            raise ValueError('Time must be in HH:MM format')
    
    @model_validator(mode='after')
    def validate_time_range(self):
        """Validate that start_time is before end_time."""
        start_time = self.start_time
        end_time = self.end_time
        
        if start_time and end_time:
            start = time.fromisoformat(start_time)
            end = time.fromisoformat(end_time)
            
            if start >= end:
                raise ValueError('start_time must be before end_time')
        
        return self


class ProfileCreateRequest(BaseModel):
    """Request model for creating a new user profile."""
    
    # Personal Information
    height_cm: float = Field(
        ..., 
        ge=50.0, 
        le=300.0, 
        description="Height in centimeters (50-300 cm)"
    )
    weight_kg: float = Field(
        ..., 
        ge=20.0, 
        le=500.0, 
        description="Weight in kilograms (20-500 kg)"
    )
    diet_type: DietType = Field(..., description="Dietary preference type")
    
    # Goals and Activity
    user_goals: List[HealthGoal] = Field(
        ..., 
        min_items=1, 
        max_items=4,
        description="User health and fitness goals"
    )
    active_hours: TimeSlot = Field(..., description="Daily active hours")
    
    # Location
    location: LocationModel = Field(..., description="User location information")
    
    # Optional fields
    weather_tag: Optional[str] = Field(
        None, 
        max_length=100, 
        description="Optional weather tag"
    )
    
    @field_validator('user_goals')
    @classmethod
    def validate_unique_goals(cls, v):
        """Ensure goals are unique."""
        if len(v) != len(set(v)):
            raise ValueError('Goals must be unique')
        return v
    


class ProfileUpdateRequest(BaseModel):
    """Request model for updating an existing user profile."""
    
    # All fields optional for updates
    height_cm: Optional[float] = Field(
        None, 
        ge=50.0, 
        le=300.0, 
        description="Height in centimeters (50-300 cm)"
    )
    weight_kg: Optional[float] = Field(
        None, 
        ge=20.0, 
        le=500.0, 
        description="Weight in kilograms (20-500 kg)"
    )
    diet_type: Optional[DietType] = Field(None, description="Dietary preference type")
    
    user_goals: Optional[List[HealthGoal]] = Field(
        None, 
        min_items=1, 
        max_items=4,
        description="User health and fitness goals"
    )
    active_hours: Optional[TimeSlot] = Field(None, description="Daily active hours")
    location: Optional[LocationModel] = Field(None, description="User location information")
    weather_tag: Optional[str] = Field(
        None, 
        max_length=100, 
        description="Optional weather tag"
    )
    
    @field_validator('user_goals')
    @classmethod
    def validate_unique_goals(cls, v):
        """Ensure goals are unique."""
        if len(v) != len(set(v)):
            raise ValueError('Goals must be unique')
        return v
    
    @model_validator(mode='after')
    def at_least_one_field(self):
        """Ensure at least one field is provided for update."""
        provided_fields = [k for k, v in self.__dict__.items() if v is not None]
        if not provided_fields:
            raise ValueError('At least one field must be provided for update')
        return self


class WeatherData(BaseModel):
    """Model for weather information."""
    temperature: float = Field(..., description="Temperature in Celsius")
    condition: str = Field(..., max_length=100, description="Weather condition")
    humidity: int = Field(..., ge=0, le=100, description="Humidity percentage")
    cached_at: datetime = Field(..., description="When data was cached")
    expires_at: datetime = Field(..., description="When cache expires")


class ProfileResponse(BaseModel):
    """Response model for profile data with calculated fields."""
    
    # Profile ID and user info
    profile_id: str = Field(..., description="Profile document ID")
    user_id: str = Field(..., description="Firebase Auth user ID")
    
    # Personal data
    height_cm: float = Field(..., description="Height in centimeters")
    weight_kg: float = Field(..., description="Weight in kilograms")
    diet_type: DietType = Field(..., description="Dietary preference")
    
    # Calculated fields
    bmi: float = Field(..., description="Calculated BMI")
    bmi_category: str = Field(..., description="BMI category classification")
    
    # Goals and activity
    user_goals: List[HealthGoal] = Field(..., description="User goals")
    active_hours: Dict[str, str] = Field(..., description="Active hours")
    
    # Location and weather
    location: Dict[str, Any] = Field(..., description="Location information")
    current_weather: Optional[WeatherData] = Field(None, description="Current weather data")
    weather_tag: Optional[str] = Field(None, description="Weather tag")
    
    # Timestamps
    created_at: datetime = Field(..., description="Profile creation timestamp")
    updated_at: datetime = Field(..., description="Last update timestamp")
    



class APIResponse(BaseModel):
    """Standardized API response format."""
    status: str = Field(..., description="Response status: success or error")
    message: str = Field(..., description="Response message")
    data: Optional[Any] = Field(None, description="Response data")
    error: Optional[Dict[str, Any]] = Field(None, description="Error details")
    


class APIResponse(BaseModel):
    """Standardized API response format."""
    status: str = Field(..., description="Response status: success or error")
    message: str = Field(..., description="Response message")
    data: Optional[Any] = Field(None, description="Response data")
    error: Optional[Dict[str, Any]] = Field(None, description="Error details")


class ErrorResponse(BaseModel):
    """Error response format."""
    status: str = Field(default="error", description="Error status")
    message: str = Field(..., description="Error message")
    error: Dict[str, Any] = Field(..., description="Error details")