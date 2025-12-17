"""
Diet Recommendation Models

Pydantic models for diet recommendation system requests and responses.
"""

from typing import Optional, List, Dict, Any, Union
from datetime import datetime, date
from pydantic import BaseModel, Field, validator
from enum import Enum


class ActivityLevelEnum(str, Enum):
    """User activity levels."""
    SEDENTARY = "sedentary"
    LIGHT = "light"
    MODERATE = "moderate"
    ACTIVE = "active"
    VERY_ACTIVE = "very_active"


class GoalEnum(str, Enum):
    """User fitness goals."""
    WEIGHT_LOSS = "weight_loss"
    MAINTENANCE = "maintenance"
    WEIGHT_GAIN = "weight_gain"
    MUSCLE_GAIN = "muscle_gain"


class DietTypeEnum(str, Enum):
    """Diet type options."""
    VEGETARIAN = "vegetarian"
    NON_VEGETARIAN = "non_vegetarian"
    VEGAN = "vegan"
    KETO = "keto"
    PALEO = "paleo"
    MEDITERRANEAN = "mediterranean"


class MealTypeEnum(str, Enum):
    """Meal types."""
    BREAKFAST = "breakfast"
    LUNCH = "lunch"
    SNACK = "snack"
    DINNER = "dinner"


# Request Models
class DietRecommendationRequest(BaseModel):
    """Request model for diet plan generation."""
    duration_days: int = Field(default=7, ge=1, le=30, description="Number of days for the plan")
    excluded_foods: Optional[List[str]] = Field(default=[], description="Foods to exclude (allergies/dislikes)")
    meal_preferences: Optional[Dict[str, Any]] = Field(default={}, description="Meal preference overrides")
    custom_calorie_target: Optional[int] = Field(default=None, ge=1000, le=5000, description="Custom daily calorie target")
    custom_macro_ratios: Optional[Dict[str, int]] = Field(default=None, description="Custom macronutrient ratios")
    custom_meal_distribution: Optional[Dict[str, int]] = Field(default=None, description="Custom meal calorie distribution")
    
    @validator("custom_macro_ratios")
    def validate_macro_ratios(cls, v):
        if v is not None:
            required_macros = {"protein", "carbs", "fats"}
            if not all(macro in v for macro in required_macros):
                raise ValueError("Macro ratios must include protein, carbs, and fats")
            if sum(v.values()) != 100:
                raise ValueError("Macro ratios must sum to 100")
        return v
    
    @validator("custom_meal_distribution")
    def validate_meal_distribution(cls, v):
        if v is not None:
            if sum(v.values()) != 100:
                raise ValueError("Meal distribution percentages must sum to 100")
        return v


class FoodItem(BaseModel):
    """Individual food item in a meal."""
    food_id: str
    name: str
    quantity: float
    unit: str = "grams"
    calories: float
    macros: Dict[str, float]
    category: str


class MealData(BaseModel):
    """Complete meal data."""
    meal_type: MealTypeEnum
    target_calories: float
    target_macros: Dict[str, float]
    foods: List[FoodItem]
    actual_calories: float
    actual_macros: Dict[str, float]
    alternatives: Optional[List[Dict[str, Any]]] = []
    preparation_time: str
    difficulty: str
    weather_optimized: bool = False


class DailyPlan(BaseModel):
    """Daily meal plan."""
    day: int
    date: str
    meals: List[MealData]
    daily_totals: Dict[str, Any]


class DietPlanResponse(BaseModel):
    """Complete diet plan response."""
    success: bool = True
    plan_id: str
    user_id: str
    created_at: datetime
    duration_days: int
    status: str = "active"
    daily_plans: List[DailyPlan]
    daily_totals: Dict[str, Any]
    shopping_list: Dict[str, List[Dict[str, Any]]]
    recommendations: List[str]
    weather_context: Dict[str, Any]
    adherence_tracking: Dict[str, Any]
    nutrition_profile: Dict[str, Any]


class MealAlternativesRequest(BaseModel):
    """Request for meal alternatives."""
    plan_id: str = Field(..., description="Diet plan ID")
    meal_type: MealTypeEnum = Field(..., description="Type of meal")
    day_number: int = Field(..., ge=1, description="Day number in the plan")
    current_meal_id: Optional[str] = Field(default=None, description="Current meal ID")
    num_alternatives: int = Field(default=3, ge=1, le=5, description="Number of alternatives")


class MealAlternativesResponse(BaseModel):
    """Response with meal alternatives."""
    success: bool = True
    plan_id: str
    meal_type: str
    day_number: int
    alternatives: List[Dict[str, Any]]
    message: str = "Alternatives generated successfully"


class FoodSwapRequest(BaseModel):
    """Request for food substitution."""
    plan_id: str = Field(..., description="Diet plan ID")
    meal_type: MealTypeEnum = Field(..., description="Type of meal")
    day_number: int = Field(..., ge=1, description="Day number")
    food_to_swap: str = Field(..., description="Food ID or category to swap")
    swap_criteria: Optional[str] = Field(default="nutrition", description="Criteria for swap selection")


class FoodSwapResponse(BaseModel):
    """Response for food substitution."""
    success: bool = True
    plan_id: str
    original_food: str
    swapped_food: Dict[str, Any]
    nutrition_impact: Dict[str, Any]
    message: str = "Food swapped successfully"


class PlanSaveRequest(BaseModel):
    """Request to save/update diet plan."""
    plan_modifications: Optional[Dict[str, Any]] = Field(default={}, description="Plan modifications")
    favorite: bool = Field(default=False, description="Mark as favorite")
    notes: Optional[str] = Field(default="", max_length=500, description="User notes")


class PlanSaveResponse(BaseModel):
    """Response for plan save operation."""
    success: bool = True
    plan_id: str
    updated_at: datetime
    message: str = "Plan saved successfully"


# Nutrition and Analysis Models
class NutritionAnalysis(BaseModel):
    """Nutrition analysis for foods/meals."""
    calories: float
    macros: Dict[str, float]
    micronutrients: Optional[Dict[str, float]] = {}
    nutritional_completeness: float = Field(ge=0, le=100, description="Completeness score out of 100")
    health_score: float = Field(ge=0, le=100, description="Health score out of 100")


class WeatherContext(BaseModel):
    """Weather context for meal recommendations."""
    location: str
    temperature: float
    humidity: float
    condition: str
    weather_category: str
    recommendations: List[str]


class UserDietaryProfile(BaseModel):
    """User's dietary profile for recommendations."""
    user_id: str
    diet_type: DietTypeEnum
    goal: GoalEnum
    activity_level: ActivityLevelEnum
    weight: float = Field(gt=0, description="Weight in kg")
    height: float = Field(gt=0, description="Height in cm")
    age: int = Field(ge=10, le=120, description="Age in years")
    gender: str = Field(regex="^(male|female)$", description="Gender")
    country: str = Field(default="india", description="Country for food localization")
    location: str = Field(default="unknown", description="City/location for weather")
    restrictions: List[str] = Field(default=[], description="Dietary restrictions/allergies")
    active_hours: Optional[Dict[str, str]] = Field(default={}, description="Active hours for meal timing")


# Meal History and Tracking Models
class MealLogEntry(BaseModel):
    """Entry for logging consumed meals."""
    user_id: str
    plan_id: str
    meal_type: MealTypeEnum
    day_number: int
    foods_consumed: List[FoodItem]
    consumed_at: datetime
    satisfaction_rating: Optional[int] = Field(default=None, ge=1, le=5, description="Satisfaction rating 1-5")
    notes: Optional[str] = Field(default="", max_length=200)


class MealLogResponse(BaseModel):
    """Response for meal logging."""
    success: bool = True
    log_id: str
    adherence_updated: bool
    completion_percentage: float
    message: str = "Meal logged successfully"


# Shopping and Planning Models
class ShoppingItem(BaseModel):
    """Shopping list item."""
    name: str
    quantity: float
    unit: str
    category: str
    estimated_cost: Optional[float] = None
    priority: Optional[str] = "medium"  # high, medium, low
    storage_tips: Optional[str] = ""


class ShoppingListResponse(BaseModel):
    """Shopping list response."""
    success: bool = True
    plan_id: str
    shopping_list: Dict[str, List[ShoppingItem]]
    total_items: int
    estimated_cost: Optional[float] = None
    preparation_tips: List[str] = []


# Error and Status Models
class DietErrorResponse(BaseModel):
    """Error response model."""
    success: bool = False
    error: str
    message: str
    correlation_id: Optional[str] = None


class DietStatusResponse(BaseModel):
    """Status response model."""
    success: bool = True
    message: str
    data: Optional[Dict[str, Any]] = None
    correlation_id: Optional[str] = None


# Validation Models
class NutritionValidation(BaseModel):
    """Nutrition plan validation results."""
    is_valid: bool
    warnings: List[str] = []
    recommendations: List[str] = []
    safety_score: float = Field(ge=0, le=100)
    compliance_level: str  # "excellent", "good", "fair", "poor"


# Search and Filter Models
class FoodSearchRequest(BaseModel):
    """Request for food search."""
    query: str = Field(..., min_length=1, max_length=100)
    category: Optional[str] = None
    diet_type: Optional[DietTypeEnum] = None
    meal_type: Optional[MealTypeEnum] = None
    max_calories: Optional[int] = Field(default=None, ge=0)
    min_protein: Optional[float] = Field(default=None, ge=0)
    country: str = Field(default="india")
    limit: int = Field(default=20, ge=1, le=50)


class FoodSearchResponse(BaseModel):
    """Response for food search."""
    success: bool = True
    query: str
    total_results: int
    foods: List[Dict[str, Any]]
    suggestions: List[str] = []


# Plan Comparison and Analytics Models
class PlanComparison(BaseModel):
    """Comparison between diet plans."""
    plan1_id: str
    plan2_id: str
    comparison_metrics: Dict[str, Any]
    recommendations: List[str]
    preferred_plan: Optional[str] = None


class PlanAnalytics(BaseModel):
    """Analytics for diet plan performance."""
    plan_id: str
    adherence_rate: float = Field(ge=0, le=100)
    nutrition_compliance: float = Field(ge=0, le=100)
    user_satisfaction: float = Field(ge=0, le=100)
    health_impact_score: float = Field(ge=0, le=100)
    recommendations_for_improvement: List[str]


# Bulk Operations Models
class BulkMealUpdate(BaseModel):
    """Bulk update for multiple meals."""
    plan_id: str
    updates: List[Dict[str, Any]]
    update_reason: str


class BulkMealUpdateResponse(BaseModel):
    """Response for bulk meal updates."""
    success: bool = True
    plan_id: str
    updated_meals: int
    failed_updates: int
    errors: List[str] = []
    message: str = "Bulk update completed"