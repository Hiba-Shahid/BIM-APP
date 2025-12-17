"""
Meal models for tracking food consumption.
"""
from datetime import datetime, date, time
from typing import Optional, List, Dict
from pydantic import BaseModel, Field, validator
from enum import Enum


class MealType(str, Enum):
    """Types of meals."""
    BREAKFAST = "breakfast"
    LUNCH = "lunch"
    DINNER = "dinner"
    SNACK = "snack"
    BRUNCH = "brunch"
    PRE_WORKOUT = "pre_workout"
    POST_WORKOUT = "post_workout"
    LATE_NIGHT = "late_night"


class FoodEntryModel(BaseModel):
    """Individual food entry within a meal."""
    
    food_id: str = Field(..., description="Reference to food item")
    food_name: str = Field(..., description="Food name for display")
    
    # Serving information
    serving_amount: float = Field(..., gt=0, description="Amount consumed")
    serving_unit: str = Field(..., description="Unit of measurement")
    serving_grams: float = Field(..., gt=0, description="Total weight in grams")
    
    # Nutritional totals for this entry
    calories: float = Field(..., ge=0, description="Total calories for this serving")
    protein_g: float = Field(..., ge=0, description="Total protein in grams")
    carbs_g: float = Field(..., ge=0, description="Total carbohydrates in grams")
    fat_g: float = Field(..., ge=0, description="Total fat in grams")
    fiber_g: float = Field(default=0, ge=0, description="Total fiber in grams")
    
    # Optional detailed nutrition
    sodium_mg: Optional[float] = Field(None, ge=0, description="Total sodium in milligrams")
    sugar_g: Optional[float] = Field(None, ge=0, description="Total sugar in grams")
    
    # Metadata
    added_at: datetime = Field(default_factory=datetime.utcnow, description="When food was added")
    notes: Optional[str] = Field(None, max_length=200, description="User notes about this food")


class MealModel(BaseModel):
    """Complete meal with multiple food entries."""
    
    meal_id: str = Field(..., description="Unique meal identifier")
    user_id: str = Field(..., description="User who logged the meal")
    
    # Meal information
    meal_type: MealType = Field(..., description="Type of meal")
    meal_date: date = Field(..., description="Date of the meal")
    meal_time: time = Field(..., description="Time of the meal")
    
    # Food entries
    foods: List[FoodEntryModel] = Field(..., description="Foods consumed in this meal")
    
    # Meal totals (calculated from food entries)
    total_calories: float = Field(..., ge=0, description="Total meal calories")
    total_protein_g: float = Field(..., ge=0, description="Total meal protein")
    total_carbs_g: float = Field(..., ge=0, description="Total meal carbohydrates")
    total_fat_g: float = Field(..., ge=0, description="Total meal fat")
    total_fiber_g: float = Field(default=0, ge=0, description="Total meal fiber")
    
    # Meal context
    location: Optional[str] = Field(None, description="Where the meal was consumed")
    mood_before: Optional[str] = Field(None, description="Mood before eating")
    mood_after: Optional[str] = Field(None, description="Mood after eating")
    hunger_before: Optional[int] = Field(None, ge=1, le=10, description="Hunger level before (1-10)")
    satisfaction_after: Optional[int] = Field(None, ge=1, le=10, description="Satisfaction after (1-10)")
    
    # Recipe/preparation info
    recipe_id: Optional[str] = Field(None, description="Reference to recipe if used")
    preparation_method: Optional[str] = Field(None, description="How food was prepared")
    
    # Social and sharing
    shared_with: Optional[List[str]] = Field(None, description="People who shared this meal")
    restaurant: Optional[str] = Field(None, description="Restaurant name if dining out")
    
    # Media attachments
    photo_urls: List[str] = Field(default_factory=list, description="Photos of the meal")
    
    # Notes and tags
    notes: Optional[str] = Field(None, max_length=500, description="General meal notes")
    tags: List[str] = Field(default_factory=list, description="Custom tags")
    
    # Timestamps
    created_at: datetime = Field(default_factory=datetime.utcnow, description="When meal was logged")
    updated_at: datetime = Field(default_factory=datetime.utcnow, description="Last update timestamp")
    
    @validator('foods')
    def validate_foods_not_empty(cls, v):
        """Ensure meal has at least one food item."""
        if len(v) == 0:
            raise ValueError('Meal must contain at least one food item')
        return v


class MealCreateModel(BaseModel):
    """Model for creating new meals."""
    
    user_id: str
    meal_type: MealType
    meal_date: date
    meal_time: time
    foods: List[FoodEntryModel]
    location: Optional[str] = None
    notes: Optional[str] = None
    
    @validator('foods')
    def validate_foods_not_empty(cls, v):
        """Ensure meal has at least one food item."""
        if len(v) == 0:
            raise ValueError('Meal must contain at least one food item')
        return v


class MealUpdateModel(BaseModel):
    """Model for updating meals."""
    
    meal_type: Optional[MealType] = None
    meal_time: Optional[time] = None
    foods: Optional[List[FoodEntryModel]] = None
    location: Optional[str] = None
    mood_before: Optional[str] = None
    mood_after: Optional[str] = None
    hunger_before: Optional[int] = None
    satisfaction_after: Optional[int] = None
    preparation_method: Optional[str] = None
    shared_with: Optional[List[str]] = None
    restaurant: Optional[str] = None
    photo_urls: Optional[List[str]] = None
    notes: Optional[str] = None
    tags: Optional[List[str]] = None
    updated_at: datetime = Field(default_factory=datetime.utcnow)


class QuickAddFoodModel(BaseModel):
    """Model for quickly adding a food to an existing meal."""
    
    meal_id: str
    food_id: str
    serving_amount: float = Field(..., gt=0)
    serving_unit: str
    notes: Optional[str] = None


class MealSummaryModel(BaseModel):
    """Summary model for meal lists and overviews."""
    
    meal_id: str
    meal_type: MealType
    meal_date: date
    meal_time: time
    total_calories: float
    food_count: int
    has_photos: bool
    created_at: datetime