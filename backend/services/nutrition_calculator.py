"""
Nutrition Calculator Service

Calculates daily calorie requirements, macronutrient distributions,
and meal calorie allocations based on user profile and goals.
"""

from typing import Dict, Any, Optional, Tuple
from enum import Enum
import math
from structlog import get_logger

from backend.services.base_service import BaseService

logger = get_logger(__name__)


class ActivityLevel(Enum):
    """Activity level multipliers for TDEE calculation."""
    SEDENTARY = 1.2  # Little or no exercise
    LIGHT = 1.375    # Light exercise 1-3 days/week
    MODERATE = 1.55  # Moderate exercise 3-5 days/week
    ACTIVE = 1.725   # Heavy exercise 6-7 days/week
    VERY_ACTIVE = 1.9  # Very heavy physical work or training


class Goal(Enum):
    """User fitness goals with calorie adjustments."""
    WEIGHT_LOSS = -500      # 500 calorie deficit
    MAINTENANCE = 0         # No adjustment
    WEIGHT_GAIN = 500       # 500 calorie surplus
    MUSCLE_GAIN = 300       # Moderate surplus for lean gains


class DietType(Enum):
    """Diet type macro distributions."""
    VEGETARIAN = {"protein": 20, "carbs": 50, "fats": 30}
    NON_VEGETARIAN = {"protein": 25, "carbs": 45, "fats": 30}
    VEGAN = {"protein": 18, "carbs": 55, "fats": 27}
    KETO = {"protein": 20, "carbs": 5, "fats": 75}
    PALEO = {"protein": 30, "carbs": 30, "fats": 40}
    MEDITERRANEAN = {"protein": 20, "carbs": 45, "fats": 35}


class NutritionCalculatorService(BaseService):
    """Service for nutrition calculations and meal planning."""
    
    def __init__(self):
        super().__init__()
        
        # Meal distribution percentages
        self.meal_distribution = {
            "breakfast": 25,
            "lunch": 35,
            "snack": 10,
            "dinner": 30
        }
    
    def calculate_bmr(
        self,
        weight_kg: float,
        height_cm: float,
        age_years: int,
        gender: str
    ) -> float:
        """
        Calculate Basal Metabolic Rate using Harris-Benedict equation.
        
        Args:
            weight_kg: Weight in kilograms
            height_cm: Height in centimeters
            age_years: Age in years
            gender: 'male' or 'female'
            
        Returns:
            BMR in calories per day
        """
        try:
            if gender.lower() == 'male':
                # Men: BMR = 88.362 + (13.397 × weight in kg) + (4.799 × height in cm) - (5.677 × age in years)
                bmr = 88.362 + (13.397 * weight_kg) + (4.799 * height_cm) - (5.677 * age_years)
            else:
                # Women: BMR = 447.593 + (9.247 × weight in kg) + (3.098 × height in cm) - (4.330 × age in years)
                bmr = 447.593 + (9.247 * weight_kg) + (3.098 * height_cm) - (4.330 * age_years)
            
            logger.info(
                "BMR calculated",
                bmr=round(bmr, 2),
                gender=gender,
                weight=weight_kg,
                height=height_cm,
                age=age_years
            )
            
            return round(bmr, 2)
            
        except Exception as e:
            logger.error(f"Error calculating BMR: {str(e)}")
            raise ValueError(f"Failed to calculate BMR: {str(e)}")
    
    def calculate_tdee(
        self,
        bmr: float,
        activity_level: str
    ) -> float:
        """
        Calculate Total Daily Energy Expenditure.
        
        Args:
            bmr: Basal Metabolic Rate
            activity_level: Activity level string
            
        Returns:
            TDEE in calories per day
        """
        try:
            activity_multiplier = ActivityLevel[activity_level.upper()].value
            tdee = bmr * activity_multiplier
            
            logger.info(
                "TDEE calculated",
                bmr=bmr,
                activity_level=activity_level,
                multiplier=activity_multiplier,
                tdee=round(tdee, 2)
            )
            
            return round(tdee, 2)
            
        except KeyError:
            logger.error(f"Invalid activity level: {activity_level}")
            raise ValueError(f"Invalid activity level: {activity_level}")
        except Exception as e:
            logger.error(f"Error calculating TDEE: {str(e)}")
            raise ValueError(f"Failed to calculate TDEE: {str(e)}")
    
    def calculate_daily_calories(
        self,
        tdee: float,
        goal: str,
        custom_adjustment: Optional[int] = None
    ) -> float:
        """
        Calculate daily calorie target based on goal.
        
        Args:
            tdee: Total Daily Energy Expenditure
            goal: Fitness goal string
            custom_adjustment: Custom calorie adjustment (overrides goal)
            
        Returns:
            Target daily calories
        """
        try:
            if custom_adjustment is not None:
                adjustment = custom_adjustment
            else:
                adjustment = Goal[goal.upper()].value
            
            target_calories = tdee + adjustment
            
            # Safety bounds
            min_calories = 1200 if True else 1500  # Assuming female/male logic would be added
            target_calories = max(target_calories, min_calories)
            
            logger.info(
                "Daily calories calculated",
                tdee=tdee,
                goal=goal,
                adjustment=adjustment,
                target_calories=round(target_calories, 2)
            )
            
            return round(target_calories, 2)
            
        except KeyError:
            logger.error(f"Invalid goal: {goal}")
            raise ValueError(f"Invalid goal: {goal}")
        except Exception as e:
            logger.error(f"Error calculating daily calories: {str(e)}")
            raise ValueError(f"Failed to calculate daily calories: {str(e)}")
    
    def calculate_macronutrient_distribution(
        self,
        daily_calories: float,
        diet_type: str,
        custom_ratios: Optional[Dict[str, int]] = None
    ) -> Dict[str, Dict[str, float]]:
        """
        Calculate macronutrient distribution in grams and calories.
        
        Args:
            daily_calories: Target daily calories
            diet_type: Type of diet
            custom_ratios: Custom macro ratios (overrides diet type)
            
        Returns:
            Dictionary with macro breakdown
        """
        try:
            if custom_ratios:
                ratios = custom_ratios
            else:
                ratios = DietType[diet_type.upper()].value
            
            # Validate ratios sum to 100
            total_ratio = sum(ratios.values())
            if total_ratio != 100:
                raise ValueError(f"Macro ratios must sum to 100, got {total_ratio}")
            
            # Calculate calories per macro
            protein_calories = daily_calories * (ratios["protein"] / 100)
            carb_calories = daily_calories * (ratios["carbs"] / 100)
            fat_calories = daily_calories * (ratios["fats"] / 100)
            
            # Convert to grams (protein: 4 cal/g, carbs: 4 cal/g, fats: 9 cal/g)
            protein_grams = protein_calories / 4
            carb_grams = carb_calories / 4
            fat_grams = fat_calories / 9
            
            macros = {
                "protein": {
                    "grams": round(protein_grams, 1),
                    "calories": round(protein_calories, 1),
                    "percentage": ratios["protein"]
                },
                "carbs": {
                    "grams": round(carb_grams, 1),
                    "calories": round(carb_calories, 1),
                    "percentage": ratios["carbs"]
                },
                "fats": {
                    "grams": round(fat_grams, 1),
                    "calories": round(fat_calories, 1),
                    "percentage": ratios["fats"]
                }
            }
            
            logger.info(
                "Macronutrient distribution calculated",
                daily_calories=daily_calories,
                diet_type=diet_type,
                macros=macros
            )
            
            return macros
            
        except KeyError:
            logger.error(f"Invalid diet type: {diet_type}")
            raise ValueError(f"Invalid diet type: {diet_type}")
        except Exception as e:
            logger.error(f"Error calculating macronutrient distribution: {str(e)}")
            raise ValueError(f"Failed to calculate macronutrient distribution: {str(e)}")
    
    def distribute_calories_across_meals(
        self,
        daily_calories: float,
        custom_distribution: Optional[Dict[str, int]] = None
    ) -> Dict[str, float]:
        """
        Distribute daily calories across meals.
        
        Args:
            daily_calories: Total daily calories
            custom_distribution: Custom meal distribution percentages
            
        Returns:
            Dictionary with calorie allocation per meal
        """
        try:
            distribution = custom_distribution or self.meal_distribution
            
            # Validate distribution sums to 100
            total_percentage = sum(distribution.values())
            if total_percentage != 100:
                raise ValueError(f"Meal distribution must sum to 100%, got {total_percentage}%")
            
            meal_calories = {}
            for meal, percentage in distribution.items():
                meal_calories[meal] = round(daily_calories * (percentage / 100), 0)
            
            logger.info(
                "Calories distributed across meals",
                daily_calories=daily_calories,
                meal_calories=meal_calories
            )
            
            return meal_calories
            
        except Exception as e:
            logger.error(f"Error distributing calories across meals: {str(e)}")
            raise ValueError(f"Failed to distribute calories across meals: {str(e)}")
    
    def calculate_meal_macros(
        self,
        meal_calories: float,
        daily_macros: Dict[str, Dict[str, float]],
        meal_type: str
    ) -> Dict[str, float]:
        """
        Calculate macronutrient targets for a specific meal.
        
        Args:
            meal_calories: Calories allocated to this meal
            daily_macros: Daily macronutrient distribution
            meal_type: Type of meal (breakfast, lunch, etc.)
            
        Returns:
            Macro targets for the meal in grams
        """
        try:
            # Calculate meal percentage of daily calories
            daily_calories = sum([macro["calories"] for macro in daily_macros.values()])
            meal_percentage = meal_calories / daily_calories
            
            meal_macros = {}
            for macro, values in daily_macros.items():
                meal_macros[macro] = round(values["grams"] * meal_percentage, 1)
            
            logger.debug(
                "Meal macros calculated",
                meal_type=meal_type,
                meal_calories=meal_calories,
                meal_macros=meal_macros
            )
            
            return meal_macros
            
        except Exception as e:
            logger.error(f"Error calculating meal macros: {str(e)}")
            raise ValueError(f"Failed to calculate meal macros: {str(e)}")
    
    def calculate_complete_nutrition_profile(
        self,
        user_profile: Dict[str, Any],
        goal: str = "maintenance",
        diet_type: str = "vegetarian",
        custom_adjustments: Optional[Dict[str, Any]] = None
    ) -> Dict[str, Any]:
        """
        Calculate complete nutrition profile for a user.
        
        Args:
            user_profile: User's physical profile and preferences
            goal: Fitness goal
            diet_type: Type of diet
            custom_adjustments: Custom overrides
            
        Returns:
            Complete nutrition profile
        """
        try:
            # Extract user data
            weight_kg = user_profile["weight"]
            height_cm = user_profile["height"]
            age_years = user_profile["age"]
            gender = user_profile["gender"]
            activity_level = user_profile.get("activity_level", "moderate")
            
            # Calculate BMR
            bmr = self.calculate_bmr(weight_kg, height_cm, age_years, gender)
            
            # Calculate TDEE
            tdee = self.calculate_tdee(bmr, activity_level)
            
            # Calculate daily calories
            daily_calories = self.calculate_daily_calories(
                tdee, 
                goal, 
                custom_adjustments.get("calorie_adjustment") if custom_adjustments else None
            )
            
            # Calculate macronutrient distribution
            daily_macros = self.calculate_macronutrient_distribution(
                daily_calories,
                diet_type,
                custom_adjustments.get("macro_ratios") if custom_adjustments else None
            )
            
            # Distribute calories across meals
            meal_calories = self.distribute_calories_across_meals(
                daily_calories,
                custom_adjustments.get("meal_distribution") if custom_adjustments else None
            )
            
            # Calculate meal-specific macros
            meal_macros = {}
            for meal, calories in meal_calories.items():
                meal_macros[meal] = self.calculate_meal_macros(calories, daily_macros, meal)
            
            nutrition_profile = {
                "user_profile": user_profile,
                "goal": goal,
                "diet_type": diet_type,
                "calculations": {
                    "bmr": bmr,
                    "tdee": tdee,
                    "daily_calories": daily_calories,
                    "daily_macros": daily_macros,
                    "meal_calories": meal_calories,
                    "meal_macros": meal_macros
                },
                "recommendations": {
                    "protein_per_kg": round(daily_macros["protein"]["grams"] / weight_kg, 2),
                    "water_intake_liters": round(weight_kg * 0.035, 1),
                    "meal_frequency": len(meal_calories),
                    "calorie_deficit_surplus": daily_calories - tdee
                }
            }
            
            logger.info(
                "Complete nutrition profile calculated",
                user_id=user_profile.get("user_id"),
                daily_calories=daily_calories,
                goal=goal,
                diet_type=diet_type
            )
            
            return nutrition_profile
            
        except Exception as e:
            logger.error(f"Error calculating nutrition profile: {str(e)}")
            raise ValueError(f"Failed to calculate nutrition profile: {str(e)}")
    
    def validate_nutrition_requirements(
        self,
        nutrition_profile: Dict[str, Any],
        user_profile: Dict[str, Any]
    ) -> Dict[str, Any]:
        """
        Validate nutrition profile meets safety requirements.
        
        Args:
            nutrition_profile: Calculated nutrition profile
            user_profile: User's profile data
            
        Returns:
            Validation results with warnings/recommendations
        """
        try:
            warnings = []
            recommendations = []
            
            calculations = nutrition_profile["calculations"]
            daily_calories = calculations["daily_calories"]
            daily_macros = calculations["daily_macros"]
            
            weight_kg = user_profile["weight"]
            gender = user_profile["gender"]
            
            # Validate minimum calories
            min_calories = 1200 if gender.lower() == 'female' else 1500
            if daily_calories < min_calories:
                warnings.append(f"Daily calories ({daily_calories}) below recommended minimum ({min_calories})")
            
            # Validate protein intake
            protein_per_kg = daily_macros["protein"]["grams"] / weight_kg
            min_protein_per_kg = 0.8
            if protein_per_kg < min_protein_per_kg:
                warnings.append(f"Protein intake ({protein_per_kg:.1f}g/kg) below minimum recommendation ({min_protein_per_kg}g/kg)")
            
            # Validate calorie deficit/surplus
            calorie_change = nutrition_profile["recommendations"]["calorie_deficit_surplus"]
            if abs(calorie_change) > 1000:
                warnings.append(f"Extreme calorie adjustment ({calorie_change}). Consider gradual approach.")
            
            # Add general recommendations
            recommendations.extend([
                "Stay hydrated throughout the day",
                "Include variety in food choices",
                "Monitor energy levels and adjust as needed",
                "Consider consulting a nutritionist for personalized advice"
            ])
            
            validation_result = {
                "is_valid": len(warnings) == 0,
                "warnings": warnings,
                "recommendations": recommendations,
                "safety_score": max(0, 100 - (len(warnings) * 25))  # Simple scoring
            }
            
            logger.info(
                "Nutrition profile validated",
                is_valid=validation_result["is_valid"],
                warnings_count=len(warnings),
                safety_score=validation_result["safety_score"]
            )
            
            return validation_result
            
        except Exception as e:
            logger.error(f"Error validating nutrition requirements: {str(e)}")
            return {
                "is_valid": False,
                "warnings": [f"Validation error: {str(e)}"],
                "recommendations": ["Please review input data and try again"],
                "safety_score": 0
            }


# Global service instance
nutrition_calculator = NutritionCalculatorService()