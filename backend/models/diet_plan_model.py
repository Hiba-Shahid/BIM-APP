"""
Diet plan model for personalized nutrition plans.
"""
from datetime import datetime, date
from typing import Optional, List, Dict
from pydantic import BaseModel, Field, validator
from enum import Enum
from .meal_model import MealType


class PlanType(str, Enum):
    """Types of diet plans."""
    WEIGHT_LOSS = "weight_loss"
    WEIGHT_GAIN = "weight_gain"
    MAINTENANCE = "maintenance"
    MUSCLE_BUILDING = "muscle_building"
    ATHLETIC_PERFORMANCE = "athletic_performance"
    MEDICAL = "medical"
    CUSTOM = "custom"


class PlanStatus(str, Enum):
    """Diet plan status."""
    DRAFT = "draft"
    ACTIVE = "active"
    PAUSED = "paused"
    COMPLETED = "completed"
    CANCELLED = "cancelled"


class MealPlanModel(BaseModel):
    """Individual meal within a diet plan."""
    
    meal_type: MealType = Field(..., description="Type of meal")
    target_calories: float = Field(..., ge=0, description="Target calories for this meal")
    target_protein_g: Optional[float] = Field(None, ge=0, description="Target protein in grams")
    target_carbs_g: Optional[float] = Field(None, ge=0, description="Target carbohydrates in grams")
    target_fat_g: Optional[float] = Field(None, ge=0, description="Target fat in grams")
    
    # Recommended foods/categories
    recommended_foods: List[str] = Field(default_factory=list, description="Recommended food IDs")
    food_categories: List[str] = Field(default_factory=list, description="Recommended food categories")
    
    # Guidelines and notes
    guidelines: Optional[str] = Field(None, description="Meal preparation guidelines")
    timing_notes: Optional[str] = Field(None, description="Timing recommendations")


class DayPlanModel(BaseModel):
    """Single day within a diet plan."""
    
    day_number: int = Field(..., ge=1, description="Day number in the plan")
    day_name: Optional[str] = Field(None, description="Optional day name (e.g., 'Monday')")
    
    # Daily targets
    daily_calories: float = Field(..., ge=0, description="Total daily calorie target")
    daily_protein_g: Optional[float] = Field(None, ge=0, description="Daily protein target")
    daily_carbs_g: Optional[float] = Field(None, ge=0, description="Daily carbohydrate target")
    daily_fat_g: Optional[float] = Field(None, ge=0, description="Daily fat target")
    daily_fiber_g: Optional[float] = Field(None, ge=0, description="Daily fiber target")
    
    # Meals for this day
    meals: List[MealPlanModel] = Field(..., description="Planned meals for the day")
    
    # Day-specific notes
    notes: Optional[str] = Field(None, description="Special notes for this day")
    exercise_recommendations: Optional[str] = Field(None, description="Exercise recommendations")
    
    @validator('meals')
    def validate_meals_not_empty(cls, v):
        """Ensure day has at least one meal."""
        if len(v) == 0:
            raise ValueError('Day plan must contain at least one meal')
        return v


class DietPlanModel(BaseModel):
    """Complete diet plan with multiple days."""
    
    plan_id: str = Field(..., description="Unique diet plan identifier")
    user_id: str = Field(..., description="User this plan belongs to")
    
    # Plan information
    name: str = Field(..., min_length=1, max_length=100, description="Diet plan name")
    description: Optional[str] = Field(None, max_length=500, description="Plan description")
    plan_type: PlanType = Field(..., description="Type of diet plan")
    status: PlanStatus = Field(default=PlanStatus.DRAFT, description="Plan status")
    
    # Duration and scheduling
    duration_days: int = Field(..., ge=1, le=365, description="Plan duration in days")
    start_date: Optional[date] = Field(None, description="Plan start date")
    end_date: Optional[date] = Field(None, description="Plan end date")
    
    # Overall targets and goals
    target_weight_change_kg: Optional[float] = Field(None, description="Target weight change")
    target_weight_change_per_week: Optional[float] = Field(None, description="Weekly weight change target")
    
    # Plan structure
    days: List[DayPlanModel] = Field(..., description="Daily plans")
    
    # Customization options
    dietary_restrictions: List[str] = Field(default_factory=list, description="Dietary restrictions to follow")
    excluded_foods: List[str] = Field(default_factory=list, description="Foods to exclude")
    preferred_foods: List[str] = Field(default_factory=list, description="Preferred foods to include")
    
    # Plan metadata
    created_by: str = Field(..., description="Who created the plan (user_id or 'system')")
    is_template: bool = Field(default=False, description="Whether this is a reusable template")
    is_public: bool = Field(default=False, description="Whether plan is publicly shareable")
    
    # Progress tracking
    adherence_score: Optional[float] = Field(None, ge=0, le=100, description="Overall adherence percentage")
    days_completed: int = Field(default=0, ge=0, description="Number of days completed")
    
    # Notes and guidelines
    general_guidelines: Optional[str] = Field(None, description="General plan guidelines")
    shopping_list: Optional[List[str]] = Field(None, description="Recommended shopping list")
    preparation_tips: Optional[str] = Field(None, description="Meal preparation tips")
    
    # Timestamps
    created_at: datetime = Field(default_factory=datetime.utcnow, description="Plan creation timestamp")
    updated_at: datetime = Field(default_factory=datetime.utcnow, description="Last update timestamp")
    
    @validator('days')
    def validate_days_not_empty(cls, v):
        """Ensure plan has at least one day."""
        if len(v) == 0:
            raise ValueError('Diet plan must contain at least one day')
        return v
    
    @validator('end_date')
    def validate_end_after_start(cls, v, values):
        """Ensure end date is after start date."""
        if v and 'start_date' in values and values['start_date']:
            if v <= values['start_date']:
                raise ValueError('End date must be after start date')
        return v


class DietPlanCreateModel(BaseModel):
    """Model for creating new diet plans."""
    
    user_id: str
    name: str
    plan_type: PlanType
    duration_days: int = Field(..., ge=1, le=365)
    days: List[DayPlanModel]
    description: Optional[str] = None
    target_weight_change_kg: Optional[float] = None
    dietary_restrictions: Optional[List[str]] = None
    
    @validator('days')
    def validate_days_not_empty(cls, v):
        """Ensure plan has at least one day."""
        if len(v) == 0:
            raise ValueError('Diet plan must contain at least one day')
        return v


class DietPlanUpdateModel(BaseModel):
    """Model for updating diet plans."""
    
    name: Optional[str] = None
    description: Optional[str] = None
    status: Optional[PlanStatus] = None
    start_date: Optional[date] = None
    end_date: Optional[date] = None
    target_weight_change_kg: Optional[float] = None
    days: Optional[List[DayPlanModel]] = None
    dietary_restrictions: Optional[List[str]] = None
    excluded_foods: Optional[List[str]] = None
    preferred_foods: Optional[List[str]] = None
    general_guidelines: Optional[str] = None
    shopping_list: Optional[List[str]] = None
    preparation_tips: Optional[str] = None
    updated_at: datetime = Field(default_factory=datetime.utcnow)


class DietPlanSummaryModel(BaseModel):
    """Summary model for diet plan lists."""
    
    plan_id: str
    name: str
    plan_type: PlanType
    status: PlanStatus
    duration_days: int
    days_completed: int
    adherence_score: Optional[float]
    start_date: Optional[date]
    created_at: datetime