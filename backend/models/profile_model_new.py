"""
User profile model for detailed user information and preferences.
"""
from datetime import datetime, date
from typing import Optional, List
from pydantic import BaseModel, Field
from enum import Enum


class Gender(str, Enum):
    """Gender options."""
    MALE = "male"
    FEMALE = "female"
    OTHER = "other"
    PREFER_NOT_TO_SAY = "prefer_not_to_say"


class ActivityLevel(str, Enum):
    """Physical activity levels."""
    SEDENTARY = "sedentary"
    LIGHTLY_ACTIVE = "lightly_active"
    MODERATELY_ACTIVE = "moderately_active"
    VERY_ACTIVE = "very_active"
    EXTREMELY_ACTIVE = "extremely_active"


class HealthGoal(str, Enum):
    """Health and fitness goals."""
    LOSE_WEIGHT = "lose_weight"
    MAINTAIN_WEIGHT = "maintain_weight"
    GAIN_WEIGHT = "gain_weight"
    BUILD_MUSCLE = "build_muscle"
    IMPROVE_HEALTH = "improve_health"
    MANAGE_CONDITION = "manage_condition"


class DietType(str, Enum):
    """Dietary preference types."""
    OMNIVORE = "omnivore"
    VEGETARIAN = "vegetarian"
    VEGAN = "vegan"
    PESCATARIAN = "pescatarian"
    KETO = "keto"
    PALEO = "paleo"
    MEDITERRANEAN = "mediterranean"
    LOW_CARB = "low_carb"
    DIABETIC = "diabetic"
    CUSTOM = "custom"


class LocationModel(BaseModel):
    """User location information."""
    address: Optional[str] = Field(None, description="Full address")
    city: Optional[str] = Field(None, description="City name")
    state: Optional[str] = Field(None, description="State or province")
    country: Optional[str] = Field(None, description="Country")
    latitude: Optional[float] = Field(None, ge=-90, le=90, description="Latitude")
    longitude: Optional[float] = Field(None, ge=-180, le=180, description="Longitude")


class ProfileModel(BaseModel):
    """Simplified user profile model."""
    
    user_id: str = Field(..., description="Reference to user UID")
    
    # Basic Information
    first_name: str = Field(..., min_length=1, max_length=50, description="First name")
    last_name: str = Field(..., min_length=1, max_length=50, description="Last name")
    date_of_birth: date = Field(..., description="Date of birth")
    gender: Gender = Field(..., description="Gender")
    
    # Physical Measurements
    height_cm: float = Field(..., ge=50, le=300, description="Height in centimeters")
    weight_kg: float = Field(..., ge=20, le=500, description="Current weight in kilograms")
    target_weight_kg: Optional[float] = Field(None, ge=20, le=500, description="Target weight")
    
    # Activity and Goals
    activity_level: ActivityLevel = Field(..., description="Physical activity level")
    health_goals: List[HealthGoal] = Field(default_factory=list, description="Health and fitness goals")
    
    # Dietary Information (simplified)
    diet_type: DietType = Field(..., description="Dietary preference")
    food_dislikes: List[str] = Field(default_factory=list, description="Disliked foods")
    allergies_list: List[str] = Field(default_factory=list, description="Food allergies (simplified)")
    medical_conditions_list: List[str] = Field(default_factory=list, description="Medical conditions (simplified)")
    
    # Nutrition Targets
    daily_calorie_target: Optional[int] = Field(None, ge=800, le=5000, description="Daily calorie target")
    protein_target_g: Optional[float] = Field(None, ge=0, description="Daily protein target in grams")
    carb_target_g: Optional[float] = Field(None, ge=0, description="Daily carbohydrate target in grams")
    fat_target_g: Optional[float] = Field(None, ge=0, description="Daily fat target in grams")
    
    # Location and Preferences
    location: Optional[LocationModel] = Field(None, description="User location")
    meal_reminder_times: List[str] = Field(default_factory=list, description="Meal reminder times")
    
    # Timestamps
    created_at: datetime = Field(default_factory=datetime.utcnow, description="Profile creation timestamp")
    updated_at: datetime = Field(default_factory=datetime.utcnow, description="Last update timestamp")
    

            date: lambda v: v.isoformat()


class ProfileCreateModel(BaseModel):
    """Model for creating a new profile."""
    
    user_id: str = Field(..., description="Reference to user UID")
    first_name: str = Field(..., min_length=1, max_length=50, description="First name")
    last_name: str = Field(..., min_length=1, max_length=50, description="Last name")
    date_of_birth: date = Field(..., description="Date of birth")
    gender: Gender = Field(..., description="Gender")
    height_cm: float = Field(..., ge=50, le=300, description="Height in centimeters")
    weight_kg: float = Field(..., ge=20, le=500, description="Current weight in kilograms")
    activity_level: ActivityLevel = Field(..., description="Physical activity level")
    diet_type: DietType = Field(..., description="Dietary preference")
    

class ProfileUpdateModel(BaseModel):
    """Model for updating an existing profile."""
    
    first_name: Optional[str] = None
    last_name: Optional[str] = None
    height_cm: Optional[float] = None
    weight_kg: Optional[float] = None
    target_weight_kg: Optional[float] = None
    activity_level: Optional[ActivityLevel] = None
    health_goals: Optional[List[HealthGoal]] = None
    diet_type: Optional[DietType] = None
    food_dislikes: Optional[List[str]] = None
    daily_calorie_target: Optional[int] = None
    meal_reminder_times: Optional[List[str]] = None
    updated_at: datetime = Field(default_factory=datetime.utcnow)