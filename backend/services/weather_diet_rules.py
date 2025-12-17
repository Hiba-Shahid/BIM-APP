"""
Weather-Based Diet Rules Service

Modifies meal recommendations based on current weather conditions
to optimize nutrition and comfort.
"""

from typing import Dict, List, Any, Optional
from enum import Enum
from structlog import get_logger

from backend.services.base_service import BaseService

logger = get_logger(__name__)


class WeatherCategory(Enum):
    """Weather condition categories."""
    HOT = "hot"          # >30°C
    WARM = "warm"        # 25-30°C
    MODERATE = "moderate" # 15-25°C
    COOL = "cool"        # 5-15°C
    COLD = "cold"        # <5°C
    RAINY = "rainy"      # Any temperature with rain
    HUMID = "humid"      # High humidity regardless of temperature


class WeatherDietRulesService(BaseService):
    """Service for applying weather-based modifications to diet plans."""
    
    def __init__(self):
        super().__init__()
        
        # Weather-based food preferences
        self.weather_rules = {
            WeatherCategory.HOT: {
                "increase": [
                    "hydrating_foods", "cooling_foods", "fresh_fruits", 
                    "salads", "cold_beverages", "yogurt", "cucumber",
                    "watermelon", "citrus_fruits", "mint", "coconut_water"
                ],
                "decrease": [
                    "heavy_meals", "fried_foods", "hot_spices", 
                    "red_meat", "hot_beverages", "warming_spices"
                ],
                "cooking_methods": ["raw", "chilled", "steamed", "grilled"],
                "avoid_methods": ["deep_frying", "heavy_curries", "hot_soups"],
                "hydration_multiplier": 1.5,
                "calorie_adjustment": -50,
                "meal_characteristics": ["light", "refreshing", "cooling"]
            },
            
            WeatherCategory.COLD: {
                "increase": [
                    "warming_foods", "hot_beverages", "soups", "stews",
                    "warming_spices", "root_vegetables", "hot_cereals",
                    "ginger", "cinnamon", "black_pepper", "garlic"
                ],
                "decrease": [
                    "cold_foods", "raw_salads", "ice_cream", 
                    "cold_beverages", "cooling_foods"
                ],
                "cooking_methods": ["slow_cooked", "braised", "hot_soups", "stewed"],
                "avoid_methods": ["cold_preparations", "raw_foods"],
                "hydration_multiplier": 1.0,
                "calorie_adjustment": 100,
                "meal_characteristics": ["warming", "comforting", "substantial"]
            },
            
            WeatherCategory.RAINY: {
                "increase": [
                    "comfort_foods", "hot_beverages", "immune_boosting",
                    "vitamin_c_rich", "antioxidants", "warming_spices",
                    "turmeric", "ginger", "garlic", "hot_soups"
                ],
                "decrease": [
                    "cold_foods", "street_foods", "raw_preparations"
                ],
                "cooking_methods": ["home_cooked", "hot_preparations", "steamed"],
                "avoid_methods": ["raw_foods", "street_food"],
                "hydration_multiplier": 1.2,
                "calorie_adjustment": 50,
                "meal_characteristics": ["comforting", "immune_supporting", "warm"]
            },
            
            WeatherCategory.HUMID: {
                "increase": [
                    "light_meals", "easy_to_digest", "hydrating_foods",
                    "electrolyte_rich", "fresh_fruits", "coconut_water"
                ],
                "decrease": [
                    "heavy_meals", "fried_foods", "excessive_salt"
                ],
                "cooking_methods": ["steamed", "grilled", "light_preparations"],
                "avoid_methods": ["deep_frying", "heavy_gravies"],
                "hydration_multiplier": 1.4,
                "calorie_adjustment": -30,
                "meal_characteristics": ["light", "easily_digestible", "hydrating"]
            }
        }
        
        # Food category mappings
        self.food_categories = {
            "hydrating_foods": [
                "cucumber", "watermelon", "coconut_water", "citrus_fruits",
                "lettuce", "tomatoes", "zucchini", "bell_peppers"
            ],
            "cooling_foods": [
                "yogurt", "mint", "coriander", "fennel", "melons",
                "leafy_greens", "coconut", "aloe_vera"
            ],
            "warming_foods": [
                "ginger", "garlic", "cinnamon", "black_pepper", "cloves",
                "root_vegetables", "nuts", "seeds", "warm_grains"
            ],
            "immune_boosting": [
                "citrus_fruits", "berries", "garlic", "ginger", "turmeric",
                "green_tea", "spinach", "broccoli", "bell_peppers"
            ],
            "comfort_foods": [
                "soups", "stews", "warm_cereals", "cooked_grains",
                "herbal_teas", "warm_milk", "porridge"
            ]
        }
    
    def get_weather_condition(self, weather_data: Dict[str, Any]) -> WeatherCategory:
        """
        Determine weather condition category from weather data.
        
        Args:
            weather_data: Weather information with temperature, humidity, precipitation
            
        Returns:
            WeatherCondition enum value
        """
        try:
            temperature = weather_data.get("temperature", 20)
            humidity = weather_data.get("humidity", 50)
            precipitation = weather_data.get("precipitation", 0)
            condition = weather_data.get("condition", "").lower()
            
            # Check for rain first
            if precipitation > 0.1 or "rain" in condition or "drizzle" in condition:
                return WeatherCategory.RAINY
            
            # Check humidity
            if humidity > 80:
                return WeatherCategory.HUMID
            
            # Temperature-based conditions
            if temperature > 30:
                return WeatherCategory.HOT
            elif temperature > 25:
                return WeatherCategory.WARM
            elif temperature > 15:
                return WeatherCategory.MODERATE
            elif temperature > 5:
                return WeatherCategory.COOL
            else:
                return WeatherCategory.COLD
                
        except Exception as e:
            logger.error(f"Error determining weather condition: {str(e)}")
            return WeatherCategory.MODERATE  # Default fallback
    
    def apply_weather_modifications(
        self,
        meal_plan: Dict[str, Any],
        weather_data: Dict[str, Any]
    ) -> Dict[str, Any]:
        """
        Apply weather-based modifications to a meal plan.
        
        Args:
            meal_plan: Original meal plan
            weather_data: Current weather information
            
        Returns:
            Modified meal plan with weather adaptations
        """
        try:
            weather_condition = self.get_weather_condition(weather_data)
            rules = self.weather_rules[weather_condition]
            
            modified_plan = meal_plan.copy()
            
            # Apply calorie adjustment
            calorie_adjustment = rules.get("calorie_adjustment", 0)
            if "daily_calories" in modified_plan:
                modified_plan["daily_calories"] += calorie_adjustment
            
            # Apply hydration adjustment
            hydration_multiplier = rules.get("hydration_multiplier", 1.0)
            if "hydration_target" in modified_plan:
                modified_plan["hydration_target"] *= hydration_multiplier
            
            # Add weather-specific recommendations
            modified_plan["weather_modifications"] = {
                "condition": weather_condition.value,
                "temperature": weather_data.get("temperature"),
                "recommendations": self._generate_weather_recommendations(weather_condition),
                "preferred_foods": rules["increase"],
                "foods_to_limit": rules["decrease"],
                "cooking_methods": rules["cooking_methods"],
                "calorie_adjustment": calorie_adjustment,
                "hydration_adjustment": hydration_multiplier
            }
            
            # Modify meal characteristics
            if "meals" in modified_plan:
                for meal in modified_plan["meals"]:
                    meal["weather_characteristics"] = rules["meal_characteristics"]
            
            logger.info(
                "Weather modifications applied",
                weather_condition=weather_condition.value,
                temperature=weather_data.get("temperature"),
                calorie_adjustment=calorie_adjustment
            )
            
            return modified_plan
            
        except Exception as e:
            logger.error(f"Error applying weather modifications: {str(e)}")
            return meal_plan  # Return original plan on error
    
    def get_weather_appropriate_foods(
        self,
        weather_condition: WeatherCondition,
        food_database: List[Dict[str, Any]],
        meal_type: str = None
    ) -> List[Dict[str, Any]]:
        """
        Filter foods appropriate for current weather conditions.
        
        Args:
            weather_condition: Current weather condition
            food_database: Available foods
            meal_type: Type of meal (optional filter)
            
        Returns:
            Filtered list of weather-appropriate foods
        """
        try:
            rules = self.weather_rules[weather_condition]
            preferred_foods = rules["increase"]
            foods_to_limit = rules["decrease"]
            
            appropriate_foods = []
            
            for food in food_database:
                food_tags = food.get("tags", [])
                food_category = food.get("category", "")
                
                # Check if food aligns with weather preferences
                is_preferred = any(
                    tag in preferred_foods or category in preferred_foods
                    for tag in food_tags
                )
                
                is_limited = any(
                    tag in foods_to_limit or category in foods_to_limit
                    for tag in food_tags
                )
                
                # Apply meal type filter if specified
                if meal_type:
                    meal_suitable = meal_type in food.get("meal_suitability", [])
                    if not meal_suitable:
                        continue
                
                # Include food if preferred and not limited
                if is_preferred and not is_limited:
                    food_copy = food.copy()
                    food_copy["weather_score"] = 1.0
                    appropriate_foods.append(food_copy)
                elif not is_limited:
                    food_copy = food.copy()
                    food_copy["weather_score"] = 0.5
                    appropriate_foods.append(food_copy)
            
            # Sort by weather appropriateness
            appropriate_foods.sort(key=lambda x: x["weather_score"], reverse=True)
            
            logger.debug(
                "Weather-appropriate foods filtered",
                weather_condition=weather_condition.value,
                total_foods=len(food_database),
                filtered_foods=len(appropriate_foods)
            )
            
            return appropriate_foods
            
        except Exception as e:
            logger.error(f"Error filtering weather-appropriate foods: {str(e)}")
            return food_database  # Return all foods on error
    
    def _generate_weather_recommendations(self, weather_condition: WeatherCondition) -> List[str]:
        """Generate weather-specific dietary recommendations."""
        recommendations = {
            WeatherCategory.HOT: [
                "Increase water intake significantly",
                "Choose light, easily digestible meals",
                "Include cooling foods like cucumber and watermelon",
                "Avoid heavy, fried foods during peak heat",
                "Consider cold soups and salads for lunch"
            ],
            WeatherCategory.COLD: [
                "Include warming spices like ginger and cinnamon",
                "Choose hot, cooked meals over cold foods",
                "Increase calorie intake slightly for warmth",
                "Drink warm beverages throughout the day",
                "Include root vegetables and warming grains"
            ],
            WeatherCategory.RAINY: [
                "Boost immunity with vitamin C rich foods",
                "Choose home-cooked over street foods",
                "Include warming spices and herbal teas",
                "Stay hydrated but avoid getting caught in rain",
                "Consider comfort foods for mood support"
            ],
            WeatherCategory.HUMID: [
                "Choose light, easy-to-digest meals",
                "Increase electrolyte intake",
                "Avoid heavy, oily foods",
                "Stay well-hydrated with natural beverages",
                "Include fresh fruits and vegetables"
            ]
        }
        
        return recommendations.get(weather_condition, [])
    
    def get_weather_cooking_suggestions(
        self,
        weather_condition: WeatherCondition
    ) -> Dict[str, List[str]]:
        """
        Get cooking method suggestions based on weather.
        
        Args:
            weather_condition: Current weather condition
            
        Returns:
            Cooking suggestions and methods to avoid
        """
        try:
            rules = self.weather_rules[weather_condition]
            
            return {
                "recommended_methods": rules["cooking_methods"],
                "avoid_methods": rules.get("avoid_methods", []),
                "tips": self._get_cooking_tips(weather_condition)
            }
            
        except Exception as e:
            logger.error(f"Error getting cooking suggestions: {str(e)}")
            return {"recommended_methods": [], "avoid_methods": [], "tips": []}
    
    def _get_cooking_tips(self, weather_condition: WeatherCondition) -> List[str]:
        """Get weather-specific cooking tips."""
        tips = {
            WeatherCategory.HOT: [
                "Use minimal heat in kitchen during peak hours",
                "Prepare cold dishes in advance",
                "Use refrigeration effectively for cooling",
                "Consider no-cook meal options"
            ],
            WeatherCategory.COLD: [
                "Use slow cooking methods for warmth",
                "Pre-heat dishes before serving",
                "Add extra warming spices",
                "Consider one-pot warm meals"
            ],
            WeatherCategory.RAINY: [
                "Focus on indoor cooking methods",
                "Use warming spices for comfort",
                "Prepare immune-boosting ingredients",
                "Make extra for leftovers"
            ]
        }
        
        return tips.get(weather_condition, [])


# Global service instance
weather_diet_rules = WeatherDietRulesService()