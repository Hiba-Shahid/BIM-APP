"""
Models package initialization.
Provides access to all Pydantic models for the BIM nutrition app.
"""

# User and profile models
from .user_model import (
    UserModel,
    UserCreateModel, 
    UserUpdateModel,
    UserRole,
    UserStatus
)

from .profile_model import (
    ProfileModel,
    ProfileCreateModel,
    ProfileUpdateModel,
    Gender,
    ActivityLevel,
    HealthGoal,
    DietType,
    LocationModel
)

# Food and nutrition models
from .food_model import (
    FoodItemModel,
    FoodCreateModel,
    FoodUpdateModel,
    FoodSearchModel,
    NutritionModel,
    ServingSizeModel,
    FoodCategory,
    ServingUnit
)

# Meal tracking models
from .meal_model import (
    MealModel,
    MealCreateModel,
    MealUpdateModel,
    MealSummaryModel,
    FoodEntryModel,
    QuickAddFoodModel,
    MealType
)

# Diet planning models
from .diet_plan_model import (
    DietPlanModel,
    DietPlanCreateModel,
    DietPlanUpdateModel,
    DietPlanSummaryModel,
    DayPlanModel,
    MealPlanModel,
    PlanType,
    PlanStatus
)

# Daily logging models
from .daily_log_model import (
    DailyLogModel,
    DailyLogCreateModel,
    DailyLogUpdateModel,
    DailyLogSummaryModel,
    WeeklyProgressModel,
    NutritionSummaryModel,
    WaterIntakeModel,
    ExerciseEntryModel,
    VitalSignsModel,
    MoodModel
)

# Additional models - TEMPORARILY DISABLED DUE TO PYDANTIC RECURSION ISSUES
# from .additional_models import (
#     FoodImageModel,
#     ImageUploadModel,
#     WeatherCacheModel,
#     WeatherRequestModel,
#     ImageType,
#     ImageStatus,
#     WeatherCondition
# )

__all__ = [
    # User models
    "UserModel",
    "UserCreateModel", 
    "UserUpdateModel",
    "UserRole",
    "UserStatus",
    
    # Profile models
    "ProfileModel",
    "ProfileCreateModel",
    "ProfileUpdateModel",
    "Gender",
    "ActivityLevel", 
    "HealthGoal",
    "DietType",
    "AllergyModel",
    "MedicalConditionModel",
    
    # Food models
    "FoodItemModel",
    "FoodCreateModel",
    "FoodUpdateModel", 
    "FoodSearchModel",
    "NutritionModel",
    "ServingSizeModel",
    "FoodCategory",
    "ServingUnit",
    
    # Meal models
    "MealModel",
    "MealCreateModel",
    "MealUpdateModel",
    "MealSummaryModel",
    "FoodEntryModel",
    "QuickAddFoodModel",
    "MealType",
    
    # Diet plan models
    "DietPlanModel",
    "DietPlanCreateModel",
    "DietPlanUpdateModel", 
    "DietPlanSummaryModel",
    "DayPlanModel",
    "MealPlanModel",
    "PlanType",
    "PlanStatus",
    
    # Daily log models
    "DailyLogModel",
    "DailyLogCreateModel",
    "DailyLogUpdateModel",
    "DailyLogSummaryModel", 
    "WeeklyProgressModel",
    "NutritionSummaryModel",
    "WaterIntakeModel",
    "ExerciseEntryModel",
    "VitalSignsModel",
    "MoodModel",
    
    # Additional models
    "FoodImageModel",
    "ImageUploadModel",
    "WeatherCacheModel",
    "WeatherRequestModel",
    "ImageType",
    "ImageStatus",
    "WeatherCondition"
]