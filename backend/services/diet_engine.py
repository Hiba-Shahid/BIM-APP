"""
Diet Engine Service

Core rule-based engine that processes user data and generates
personalized meal plans using nutrition calculation, weather rules,
food mappings, and diet templates.
"""

import json
import os
from typing import Dict, List, Any, Optional, Tuple
from datetime import datetime, timedelta
from structlog import get_logger

from backend.services.base_service import BaseService
from backend.services.nutrition_calculator import nutrition_calculator
from backend.services.weather_diet_rules import weather_diet_rules
from backend.services.weather_service import weather_service
from backend.config import get_settings

logger = get_logger(__name__)
settings = get_settings()


class DietEngineService(BaseService):
    """Main diet recommendation engine service."""
    
    def __init__(self):
        super().__init__()
        self.diet_plans_collection = "diet_plans"
        self.food_database_collection = "food_database"
        self.meal_history_collection = "meal_history"
        
        # Load diet templates and food mappings
        self.diet_templates = {}
        self.food_mappings = {}
        self._load_data_files()
    
    def _load_data_files(self):
        """Load diet templates and food mappings from data files."""
        try:
            # Load diet templates
            template_dir = os.path.join(os.path.dirname(os.path.dirname(__file__)), "data", "diet_templates")
            for filename in os.listdir(template_dir):
                if filename.endswith('.json'):
                    template_name = filename.replace('_template.json', '')
                    with open(os.path.join(template_dir, filename), 'r') as f:
                        self.diet_templates[template_name] = json.load(f)
            
            # Load food mappings
            mapping_dir = os.path.join(os.path.dirname(os.path.dirname(__file__)), "data", "food_mappings")
            for filename in os.listdir(mapping_dir):
                if filename.endswith('.json'):
                    country_name = filename.replace('_foods.json', '')
                    with open(os.path.join(mapping_dir, filename), 'r') as f:
                        self.food_mappings[country_name] = json.load(f)
            
            logger.info(
                "Data files loaded",
                diet_templates=list(self.diet_templates.keys()),
                food_mappings=list(self.food_mappings.keys())
            )
            
        except Exception as e:
            logger.error(f"Error loading data files: {str(e)}")
            # Initialize empty if files not found
            self.diet_templates = {}
            self.food_mappings = {}
    
    async def generate_diet_plan(
        self,
        user_id: str,
        user_profile: Dict[str, Any],
        duration_days: int = 7,
        preferences: Optional[Dict[str, Any]] = None
    ) -> Dict[str, Any]:
        """
        Generate a complete personalized diet plan.
        
        Args:
            user_id: User identifier
            user_profile: User's profile with physical data and preferences
            duration_days: Number of days for the plan
            preferences: Additional preferences and overrides
            
        Returns:
            Complete diet plan with meals, nutrition, and recommendations
        """
        try:
            logger.info(
                "Generating diet plan",
                user_id=user_id,
                duration_days=duration_days,
                diet_type=user_profile.get("diet_type"),
                goal=user_profile.get("goal")
            )
            
            # Get user's location and weather data
            location = user_profile.get("location", "unknown")
            weather_data = await self._get_current_weather(location)
            
            # Calculate nutrition profile
            nutrition_profile = nutrition_calculator.calculate_complete_nutrition_profile(
                user_profile,
                user_profile.get("goal", "maintenance"),
                user_profile.get("diet_type", "vegetarian"),
                preferences
            )
            
            # Apply weather modifications
            modified_nutrition = weather_diet_rules.apply_weather_modifications(
                nutrition_profile["calculations"],
                weather_data
            )
            
            # Get appropriate diet template
            diet_template = self._get_diet_template(user_profile.get("diet_type", "vegetarian"))
            
            # Get country-specific food database
            country_foods = self._get_country_food_database(user_profile.get("country", "india"))
            
            # Generate daily meal plans
            daily_plans = []
            for day in range(duration_days):
                daily_plan = await self._generate_daily_meal_plan(
                    day + 1,
                    modified_nutrition,
                    diet_template,
                    country_foods,
                    weather_data,
                    user_profile,
                    preferences
                )
                daily_plans.append(daily_plan)
            
            # Create shopping list
            shopping_list = self._generate_shopping_list(daily_plans)
            
            # Generate plan metadata
            plan_id = f"plan_{user_id}_{int(datetime.utcnow().timestamp())}"
            
            diet_plan = {
                "plan_id": plan_id,
                "user_id": user_id,
                "created_at": datetime.utcnow(),
                "duration_days": duration_days,
                "status": "active",
                "user_profile": user_profile,
                "nutrition_profile": nutrition_profile,
                "weather_context": {
                    "location": location,
                    "weather_data": weather_data,
                    "modifications_applied": modified_nutrition.get("weather_modifications", {})
                },
                "daily_plans": daily_plans,
                "daily_totals": self._calculate_daily_totals(daily_plans[0]),  # Use first day as template
                "shopping_list": shopping_list,
                "recommendations": self._generate_plan_recommendations(
                    user_profile, nutrition_profile, weather_data
                ),
                "adherence_tracking": {
                    "meals_completed": 0,
                    "total_meals": len(daily_plans) * len(daily_plans[0]["meals"]),
                    "completion_percentage": 0.0
                }
            }
            
            # Save to database
            await self._save_diet_plan(diet_plan)
            
            logger.info(
                "Diet plan generated successfully",
                plan_id=plan_id,
                user_id=user_id,
                total_meals=diet_plan["adherence_tracking"]["total_meals"]
            )
            
            return diet_plan
            
        except Exception as e:
            logger.error(f"Error generating diet plan: {str(e)}")
            raise ValueError(f"Failed to generate diet plan: {str(e)}")
    
    async def _generate_daily_meal_plan(
        self,
        day_number: int,
        nutrition_data: Dict[str, Any],
        diet_template: Dict[str, Any],
        country_foods: Dict[str, Any],
        weather_data: Dict[str, Any],
        user_profile: Dict[str, Any],
        preferences: Optional[Dict[str, Any]] = None
    ) -> Dict[str, Any]:
        """Generate meal plan for a single day."""
        try:
            meal_calories = nutrition_data["meal_calories"]
            meal_macros = nutrition_data["meal_macros"]
            
            daily_meals = []
            
            for meal_type in ["breakfast", "lunch", "snack", "dinner"]:
                meal = await self._generate_single_meal(
                    meal_type,
                    meal_calories[meal_type],
                    meal_macros[meal_type],
                    diet_template,
                    country_foods,
                    weather_data,
                    user_profile,
                    preferences
                )
                daily_meals.append(meal)
            
            return {
                "day": day_number,
                "date": (datetime.utcnow() + timedelta(days=day_number - 1)).strftime("%Y-%m-%d"),
                "meals": daily_meals,
                "daily_totals": self._calculate_daily_totals({"meals": daily_meals})
            }
            
        except Exception as e:
            logger.error(f"Error generating daily meal plan: {str(e)}")
            raise ValueError(f"Failed to generate daily meal plan: {str(e)}")
    
    async def _generate_single_meal(
        self,
        meal_type: str,
        target_calories: float,
        target_macros: Dict[str, float],
        diet_template: Dict[str, Any],
        country_foods: Dict[str, Any],
        weather_data: Dict[str, Any],
        user_profile: Dict[str, Any],
        preferences: Optional[Dict[str, Any]] = None
    ) -> Dict[str, Any]:
        """Generate a single meal with food items and portions."""
        try:
            # Get weather condition for filtering
            weather_condition = weather_diet_rules.get_weather_condition(weather_data)
            
            # Get meal-appropriate foods
            available_foods = self._get_meal_appropriate_foods(
                meal_type, 
                country_foods,
                diet_template,
                user_profile.get("restrictions", [])
            )
            
            # Apply weather filtering
            weather_foods = weather_diet_rules.get_weather_appropriate_foods(
                weather_condition,
                available_foods,
                meal_type
            )
            
            # Select foods to meet nutrition targets
            selected_foods = self._select_foods_for_meal(
                weather_foods,
                target_calories,
                target_macros,
                meal_type
            )
            
            # Generate alternatives
            alternatives = self._generate_meal_alternatives(
                selected_foods,
                target_calories,
                target_macros,
                weather_foods
            )
            
            meal_data = {
                "meal_type": meal_type,
                "target_calories": target_calories,
                "target_macros": target_macros,
                "foods": selected_foods,
                "actual_calories": sum(food["calories"] for food in selected_foods),
                "actual_macros": self._calculate_meal_macros(selected_foods),
                "alternatives": alternatives,
                "preparation_time": self._estimate_preparation_time(selected_foods),
                "difficulty": self._assess_meal_difficulty(selected_foods),
                "weather_optimized": True
            }
            
            return meal_data
            
        except Exception as e:
            logger.error(f"Error generating single meal: {str(e)}")
            return self._create_fallback_meal(meal_type, target_calories, target_macros)
    
    def _get_meal_appropriate_foods(
        self,
        meal_type: str,
        country_foods: Dict[str, Any],
        diet_template: Dict[str, Any],
        restrictions: List[str]
    ) -> List[Dict[str, Any]]:
        """Filter foods appropriate for meal type and dietary restrictions."""
        appropriate_foods = []
        
        try:
            # Extract all foods from country database
            all_foods = []
            for category, foods in country_foods.get("food_categories", {}).items():
                all_foods.extend(foods)
            
            for food in all_foods:
                # Check meal suitability
                if meal_type not in food.get("meal_suitability", []):
                    continue
                
                # Check diet compatibility
                diet_type = diet_template.get("diet_name", "").lower()
                if diet_type not in food.get("diet_compatibility", []):
                    continue
                
                # Check restrictions
                food_tags = food.get("tags", [])
                if any(restriction in food_tags for restriction in restrictions):
                    continue
                
                appropriate_foods.append(food)
            
            return appropriate_foods
            
        except Exception as e:
            logger.error(f"Error filtering meal-appropriate foods: {str(e)}")
            return []
    
    def _select_foods_for_meal(
        self,
        available_foods: List[Dict[str, Any]],
        target_calories: float,
        target_macros: Dict[str, float],
        meal_type: str
    ) -> List[Dict[str, Any]]:
        """Select and portion foods to meet meal nutrition targets."""
        try:
            selected_foods = []
            remaining_calories = target_calories
            remaining_macros = target_macros.copy()
            
            # Categorize foods by primary nutrient
            proteins = [f for f in available_foods if "protein" in f.get("tags", [])]
            carbs = [f for f in available_foods if "carbohydrate" in f.get("tags", [])]
            vegetables = [f for f in available_foods if f.get("category") in ["vegetable", "leafy_green"]]
            
            # Select primary protein (aim for 30-40% of meal calories)
            if proteins:
                protein_food = proteins[0]  # Simple selection - could be more sophisticated
                protein_calories = remaining_calories * 0.35
                portion_size = self._calculate_portion_size(protein_food, protein_calories)
                
                selected_foods.append({
                    "food_id": protein_food["food_id"],
                    "name": protein_food["name"],
                    "quantity": portion_size,
                    "unit": "grams",
                    "calories": protein_calories,
                    "macros": self._scale_nutrition(protein_food, portion_size),
                    "category": "protein"
                })
                remaining_calories -= protein_calories
            
            # Select carbohydrate source (aim for 40-50% of remaining calories)
            if carbs and remaining_calories > 50:
                carb_food = carbs[0]
                carb_calories = remaining_calories * 0.45
                portion_size = self._calculate_portion_size(carb_food, carb_calories)
                
                selected_foods.append({
                    "food_id": carb_food["food_id"],
                    "name": carb_food["name"],
                    "quantity": portion_size,
                    "unit": "grams",
                    "calories": carb_calories,
                    "macros": self._scale_nutrition(carb_food, portion_size),
                    "category": "carbohydrate"
                })
                remaining_calories -= carb_calories
            
            # Add vegetables (use remaining calories)
            if vegetables and remaining_calories > 20:
                veg_food = vegetables[0]
                portion_size = self._calculate_portion_size(veg_food, remaining_calories)
                
                selected_foods.append({
                    "food_id": veg_food["food_id"],
                    "name": veg_food["name"],
                    "quantity": portion_size,
                    "unit": "grams",
                    "calories": remaining_calories,
                    "macros": self._scale_nutrition(veg_food, portion_size),
                    "category": "vegetable"
                })
            
            return selected_foods
            
        except Exception as e:
            logger.error(f"Error selecting foods for meal: {str(e)}")
            return []
    
    def _calculate_portion_size(self, food: Dict[str, Any], target_calories: float) -> float:
        """Calculate portion size to achieve target calories."""
        try:
            food_calories_per_100g = food["nutrition_per_100g"]["calories"]
            portion_grams = (target_calories / food_calories_per_100g) * 100
            return round(portion_grams, 1)
        except:
            return 100.0  # Fallback portion size
    
    def _scale_nutrition(self, food: Dict[str, Any], portion_grams: float) -> Dict[str, float]:
        """Scale nutrition values for specific portion size."""
        try:
            nutrition_per_100g = food["nutrition_per_100g"]
            scale_factor = portion_grams / 100
            
            return {
                "protein": round(nutrition_per_100g["protein"] * scale_factor, 1),
                "carbs": round(nutrition_per_100g["carbs"] * scale_factor, 1),
                "fats": round(nutrition_per_100g["fats"] * scale_factor, 1),
                "fiber": round(nutrition_per_100g.get("fiber", 0) * scale_factor, 1)
            }
        except:
            return {"protein": 0, "carbs": 0, "fats": 0, "fiber": 0}
    
    def _generate_meal_alternatives(
        self,
        original_foods: List[Dict[str, Any]],
        target_calories: float,
        target_macros: Dict[str, float],
        available_foods: List[Dict[str, Any]]
    ) -> List[Dict[str, Any]]:
        """Generate alternative meal options with similar nutrition."""
        alternatives = []
        
        try:
            # Generate 2-3 alternatives by swapping foods
            for i in range(min(3, len(available_foods))):
                # Simple alternative generation - could be more sophisticated
                alt_foods = self._select_foods_for_meal(
                    available_foods[i:], target_calories, target_macros, "alternative"
                )
                
                if alt_foods:
                    alternatives.append({
                        "alternative_id": i + 1,
                        "foods": alt_foods,
                        "calories": sum(food["calories"] for food in alt_foods),
                        "macros": self._calculate_meal_macros(alt_foods)
                    })
            
            return alternatives
            
        except Exception as e:
            logger.error(f"Error generating meal alternatives: {str(e)}")
            return []
    
    def _calculate_meal_macros(self, foods: List[Dict[str, Any]]) -> Dict[str, float]:
        """Calculate total macros for a meal."""
        totals = {"protein": 0, "carbs": 0, "fats": 0, "fiber": 0}
        
        for food in foods:
            macros = food.get("macros", {})
            for macro in totals:
                totals[macro] += macros.get(macro, 0)
        
        return {k: round(v, 1) for k, v in totals.items()}
    
    def _calculate_daily_totals(self, daily_plan: Dict[str, Any]) -> Dict[str, Any]:
        """Calculate daily nutrition totals."""
        try:
            total_calories = 0
            total_macros = {"protein": 0, "carbs": 0, "fats": 0, "fiber": 0}
            
            for meal in daily_plan.get("meals", []):
                total_calories += meal.get("actual_calories", 0)
                meal_macros = meal.get("actual_macros", {})
                
                for macro in total_macros:
                    total_macros[macro] += meal_macros.get(macro, 0)
            
            return {
                "calories": round(total_calories, 0),
                "macros": {k: round(v, 1) for k, v in total_macros.items()},
                "macro_percentages": self._calculate_macro_percentages(total_calories, total_macros)
            }
            
        except Exception as e:
            logger.error(f"Error calculating daily totals: {str(e)}")
            return {"calories": 0, "macros": {}, "macro_percentages": {}}
    
    def _calculate_macro_percentages(self, total_calories: float, macros: Dict[str, float]) -> Dict[str, float]:
        """Calculate macro percentages of total calories."""
        try:
            if total_calories == 0:
                return {"protein": 0, "carbs": 0, "fats": 0}
            
            protein_cal = macros["protein"] * 4
            carb_cal = macros["carbs"] * 4
            fat_cal = macros["fats"] * 9
            
            return {
                "protein": round((protein_cal / total_calories) * 100, 1),
                "carbs": round((carb_cal / total_calories) * 100, 1),
                "fats": round((fat_cal / total_calories) * 100, 1)
            }
        except:
            return {"protein": 0, "carbs": 0, "fats": 0}
    
    def _generate_shopping_list(self, daily_plans: List[Dict[str, Any]]) -> Dict[str, List[Dict[str, Any]]]:
        """Generate consolidated shopping list from meal plans."""
        try:
            shopping_items = {}
            
            for daily_plan in daily_plans:
                for meal in daily_plan.get("meals", []):
                    for food in meal.get("foods", []):
                        food_id = food["food_id"]
                        
                        if food_id in shopping_items:
                            shopping_items[food_id]["quantity"] += food["quantity"]
                        else:
                            shopping_items[food_id] = {
                                "name": food["name"],
                                "quantity": food["quantity"],
                                "unit": food["unit"],
                                "category": food.get("category", "other")
                            }
            
            # Group by category
            categorized_list = {}
            for item in shopping_items.values():
                category = item["category"]
                if category not in categorized_list:
                    categorized_list[category] = []
                categorized_list[category].append(item)
            
            return categorized_list
            
        except Exception as e:
            logger.error(f"Error generating shopping list: {str(e)}")
            return {}
    
    def _generate_plan_recommendations(
        self,
        user_profile: Dict[str, Any],
        nutrition_profile: Dict[str, Any],
        weather_data: Dict[str, Any]
    ) -> List[str]:
        """Generate personalized recommendations for the diet plan."""
        recommendations = []
        
        try:
            # Goal-specific recommendations
            goal = user_profile.get("goal", "maintenance")
            if goal == "weight_loss":
                recommendations.extend([
                    "Focus on portion control and mindful eating",
                    "Include high-fiber foods to increase satiety",
                    "Stay hydrated throughout the day"
                ])
            elif goal == "weight_gain":
                recommendations.extend([
                    "Include healthy calorie-dense foods",
                    "Eat frequent, smaller meals throughout the day",
                    "Consider post-workout nutrition timing"
                ])
            
            # Weather-specific recommendations
            weather_condition = weather_diet_rules.get_weather_condition(weather_data)
            weather_recs = weather_diet_rules._generate_weather_recommendations(weather_condition)
            recommendations.extend(weather_recs[:2])  # Add top 2 weather recommendations
            
            # General health recommendations
            recommendations.extend([
                "Aim for variety in your food choices",
                "Listen to your body's hunger and fullness cues",
                "Consider meal prep for busy days",
                "Stay consistent with meal timing"
            ])
            
            return recommendations
            
        except Exception as e:
            logger.error(f"Error generating recommendations: {str(e)}")
            return ["Follow the meal plan consistently", "Stay hydrated", "Get adequate rest"]
    
    async def _get_current_weather(self, location: str) -> Dict[str, Any]:
        """Get current weather data for location."""
        try:
            # Use the existing weather service
            weather_data = await weather_service.get_weather_data(location)
            return weather_data
        except Exception as e:
            logger.warning(f"Could not get weather data: {str(e)}")
            return {"temperature": 20, "humidity": 50, "condition": "moderate"}
    
    def _get_diet_template(self, diet_type: str) -> Dict[str, Any]:
        """Get diet template for specified diet type."""
        template = self.diet_templates.get(diet_type.lower())
        if not template:
            logger.warning(f"Diet template not found for {diet_type}, using vegetarian")
            template = self.diet_templates.get("vegetarian", {})
        return template
    
    def _get_country_food_database(self, country: str) -> Dict[str, Any]:
        """Get food database for specified country."""
        foods = self.food_mappings.get(country.lower())
        if not foods:
            logger.warning(f"Food mapping not found for {country}, using india")
            foods = self.food_mappings.get("india", {})
        return foods
    
    async def _save_diet_plan(self, diet_plan: Dict[str, Any]):
        """Save diet plan to Firestore."""
        try:
            doc_ref = self.db.collection(self.diet_plans_collection).document(diet_plan["plan_id"])
            await self._run_async_operation(doc_ref.set, diet_plan)
            logger.info("Diet plan saved", plan_id=diet_plan["plan_id"])
        except Exception as e:
            logger.error(f"Error saving diet plan: {str(e)}")
            raise
    
    def _create_fallback_meal(
        self,
        meal_type: str,
        target_calories: float,
        target_macros: Dict[str, float]
    ) -> Dict[str, Any]:
        """Create a basic fallback meal when generation fails."""
        return {
            "meal_type": meal_type,
            "target_calories": target_calories,
            "target_macros": target_macros,
            "foods": [
                {
                    "food_id": "fallback_meal",
                    "name": f"Balanced {meal_type}",
                    "quantity": 100,
                    "unit": "grams",
                    "calories": target_calories,
                    "macros": target_macros,
                    "category": "mixed"
                }
            ],
            "actual_calories": target_calories,
            "actual_macros": target_macros,
            "alternatives": [],
            "preparation_time": "15 minutes",
            "difficulty": "easy",
            "weather_optimized": False,
            "note": "Fallback meal - please customize based on preferences"
        }
    
    def _estimate_preparation_time(self, foods: List[Dict[str, Any]]) -> str:
        """Estimate total preparation time for meal."""
        # Simple estimation - could be more sophisticated
        total_foods = len(foods)
        if total_foods <= 2:
            return "10-15 minutes"
        elif total_foods <= 4:
            return "20-30 minutes"
        else:
            return "30-45 minutes"
    
    def _assess_meal_difficulty(self, foods: List[Dict[str, Any]]) -> str:
        """Assess cooking difficulty level for meal."""
        # Simple assessment - could be more sophisticated
        total_foods = len(foods)
        if total_foods <= 2:
            return "easy"
        elif total_foods <= 4:
            return "moderate"
        else:
            return "complex"


# Global service instance
diet_engine = DietEngineService()