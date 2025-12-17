"""
Meal Swap Engine Service

Provides intelligent food substitution and meal alternative generation
based on nutritional equivalence, dietary preferences, and user history.
"""

from typing import Dict, List, Any, Optional, Tuple
import math
from structlog import get_logger

from backend.services.base_service import BaseService

logger = get_logger(__name__)


class MealSwapEngineService(BaseService):
    """Service for intelligent meal and food substitutions."""
    
    def __init__(self):
        super().__init__()
        self.swap_history_collection = "swap_history"
        
        # Nutritional tolerance for swaps (percentage)
        self.calorie_tolerance = 0.15  # ±15%
        self.macro_tolerance = 0.20    # ±20%
        
        # Food category swap mappings
        self.swap_categories = {
            "protein": {
                "vegetarian": [
                    {"name": "lentils", "swap_rating": 0.9},
                    {"name": "chickpeas", "swap_rating": 0.8},
                    {"name": "tofu", "swap_rating": 0.85},
                    {"name": "paneer", "swap_rating": 0.8},
                    {"name": "eggs", "swap_rating": 0.9},
                    {"name": "greek_yogurt", "swap_rating": 0.7}
                ],
                "non_vegetarian": [
                    {"name": "chicken_breast", "swap_rating": 1.0},
                    {"name": "fish", "swap_rating": 0.95},
                    {"name": "lean_beef", "swap_rating": 0.8},
                    {"name": "turkey", "swap_rating": 0.9},
                    {"name": "prawns", "swap_rating": 0.85}
                ]
            },
            "carbohydrate": {
                "grains": [
                    {"name": "brown_rice", "swap_rating": 1.0},
                    {"name": "quinoa", "swap_rating": 0.9},
                    {"name": "whole_wheat", "swap_rating": 0.85},
                    {"name": "oats", "swap_rating": 0.8},
                    {"name": "millet", "swap_rating": 0.75}
                ],
                "starchy_vegetables": [
                    {"name": "sweet_potato", "swap_rating": 0.9},
                    {"name": "potato", "swap_rating": 0.8},
                    {"name": "corn", "swap_rating": 0.7}
                ]
            },
            "vegetable": {
                "leafy_greens": [
                    {"name": "spinach", "swap_rating": 1.0},
                    {"name": "kale", "swap_rating": 0.9},
                    {"name": "lettuce", "swap_rating": 0.7}
                ],
                "cruciferous": [
                    {"name": "broccoli", "swap_rating": 1.0},
                    {"name": "cauliflower", "swap_rating": 0.9},
                    {"name": "cabbage", "swap_rating": 0.8}
                ],
                "colorful_vegetables": [
                    {"name": "bell_peppers", "swap_rating": 1.0},
                    {"name": "carrots", "swap_rating": 0.9},
                    {"name": "tomatoes", "swap_rating": 0.8}
                ]
            }
        }
        
        # Preparation complexity mappings
        self.complexity_levels = {
            "quick": ["raw", "steamed", "boiled", "microwaved"],
            "moderate": ["grilled", "sautéed", "baked", "stir_fried"],
            "complex": ["braised", "slow_cooked", "deep_fried", "multiple_steps"]
        }
    
    async def find_food_substitutes(
        self,
        original_food: Dict[str, Any],
        available_foods: List[Dict[str, Any]],
        user_preferences: Dict[str, Any],
        context: Optional[Dict[str, Any]] = None
    ) -> List[Dict[str, Any]]:
        """
        Find suitable food substitutes based on nutritional similarity.
        
        Args:
            original_food: Food item to substitute
            available_foods: List of available alternative foods
            user_preferences: User dietary preferences and restrictions
            context: Additional context (meal type, weather, etc.)
            
        Returns:
            List of suitable substitutes ranked by compatibility
        """
        try:
            substitutes = []
            original_nutrition = original_food.get("nutrition_per_100g", {})
            original_category = original_food.get("category", "")
            
            for food in available_foods:
                # Skip same food
                if food.get("food_id") == original_food.get("food_id"):
                    continue
                
                # Check basic compatibility
                if not self._check_basic_compatibility(food, user_preferences):
                    continue
                
                # Calculate nutritional similarity
                nutrition_score = self._calculate_nutrition_similarity(
                    original_nutrition,
                    food.get("nutrition_per_100g", {})
                )
                
                # Calculate category compatibility
                category_score = self._calculate_category_compatibility(
                    original_category,
                    food.get("category", "")
                )
                
                # Calculate preparation similarity
                prep_score = self._calculate_preparation_similarity(
                    original_food,
                    food,
                    context
                )
                
                # Check user preference history
                preference_score = await self._get_user_preference_score(
                    food,
                    user_preferences.get("user_id")
                )
                
                # Calculate overall compatibility score
                overall_score = (
                    nutrition_score * 0.4 +
                    category_score * 0.3 +
                    prep_score * 0.2 +
                    preference_score * 0.1
                )
                
                if overall_score > 0.6:  # Minimum threshold
                    substitute = {
                        "food": food,
                        "compatibility_score": round(overall_score, 2),
                        "nutrition_similarity": round(nutrition_score, 2),
                        "category_match": round(category_score, 2),
                        "preparation_match": round(prep_score, 2),
                        "user_preference": round(preference_score, 2),
                        "swap_reasons": self._generate_swap_reasons(
                            original_food, food, overall_score
                        )
                    }
                    substitutes.append(substitute)
            
            # Sort by compatibility score
            substitutes.sort(key=lambda x: x["compatibility_score"], reverse=True)
            
            logger.info(
                "Food substitutes found",
                original_food=original_food.get("name"),
                substitutes_count=len(substitutes)
            )
            
            return substitutes[:5]  # Return top 5 substitutes
            
        except Exception as e:
            logger.error(f"Error finding food substitutes: {str(e)}")
            return []
    
    async def generate_meal_alternatives(
        self,
        original_meal: Dict[str, Any],
        available_foods: List[Dict[str, Any]],
        user_preferences: Dict[str, Any],
        num_alternatives: int = 3
    ) -> List[Dict[str, Any]]:
        """
        Generate alternative meal options with similar nutrition profile.
        
        Args:
            original_meal: Original meal to find alternatives for
            available_foods: Available food database
            user_preferences: User preferences and restrictions
            num_alternatives: Number of alternatives to generate
            
        Returns:
            List of alternative meals
        """
        try:
            alternatives = []
            target_calories = original_meal.get("actual_calories", 0)
            target_macros = original_meal.get("actual_macros", {})
            meal_type = original_meal.get("meal_type", "")
            
            # Generate multiple alternative attempts
            for i in range(num_alternatives * 2):  # Generate extra to filter best
                alternative = await self._generate_single_alternative(
                    target_calories,
                    target_macros,
                    meal_type,
                    available_foods,
                    user_preferences,
                    [alt.get("alternative_id", "") for alt in alternatives]  # Avoid duplicates
                )
                
                if alternative and self._validate_alternative(alternative, target_calories, target_macros):
                    alternatives.append(alternative)
                    
                    if len(alternatives) >= num_alternatives:
                        break
            
            logger.info(
                "Meal alternatives generated",
                original_meal=meal_type,
                alternatives_count=len(alternatives),
                target_calories=target_calories
            )
            
            return alternatives
            
        except Exception as e:
            logger.error(f"Error generating meal alternatives: {str(e)}")
            return []
    
    async def swap_meal_component(
        self,
        meal: Dict[str, Any],
        component_to_swap: str,
        available_foods: List[Dict[str, Any]],
        user_preferences: Dict[str, Any]
    ) -> Optional[Dict[str, Any]]:
        """
        Swap a specific component of a meal while maintaining nutrition balance.
        
        Args:
            meal: Original meal
            component_to_swap: Food ID or category to swap
            available_foods: Available alternative foods
            user_preferences: User preferences
            
        Returns:
            Modified meal with swapped component or None if swap not possible
        """
        try:
            meal_foods = meal.get("foods", [])
            component_found = False
            
            # Find the component to swap
            for i, food in enumerate(meal_foods):
                if (food.get("food_id") == component_to_swap or 
                    food.get("category") == component_to_swap):
                    
                    # Find substitutes for this food
                    substitutes = await self.find_food_substitutes(
                        food,
                        available_foods,
                        user_preferences,
                        {"meal_type": meal.get("meal_type")}
                    )
                    
                    if substitutes:
                        best_substitute = substitutes[0]["food"]
                        
                        # Calculate new portion size to match calories
                        original_calories = food.get("calories", 0)
                        new_portion = self._calculate_equivalent_portion(
                            best_substitute,
                            original_calories
                        )
                        
                        # Create new food entry
                        new_food = {
                            "food_id": best_substitute["food_id"],
                            "name": best_substitute["name"],
                            "quantity": new_portion,
                            "unit": "grams",
                            "calories": original_calories,
                            "macros": self._scale_nutrition(best_substitute, new_portion),
                            "category": best_substitute.get("category"),
                            "swapped_from": food["name"]
                        }
                        
                        # Replace in meal
                        meal_foods[i] = new_food
                        component_found = True
                        break
            
            if not component_found:
                return None
            
            # Recalculate meal totals
            modified_meal = meal.copy()
            modified_meal["foods"] = meal_foods
            modified_meal["actual_calories"] = sum(f.get("calories", 0) for f in meal_foods)
            modified_meal["actual_macros"] = self._calculate_total_macros(meal_foods)
            modified_meal["swap_applied"] = True
            
            # Record swap in history
            await self._record_swap_history(
                user_preferences.get("user_id"),
                component_to_swap,
                new_food["food_id"],
                "component_swap"
            )
            
            logger.info(
                "Meal component swapped",
                original_component=component_to_swap,
                new_component=new_food["name"],
                meal_type=meal.get("meal_type")
            )
            
            return modified_meal
            
        except Exception as e:
            logger.error(f"Error swapping meal component: {str(e)}")
            return None
    
    async def get_quick_swap_suggestions(
        self,
        meal: Dict[str, Any],
        user_preferences: Dict[str, Any],
        swap_criteria: str = "preparation_time"
    ) -> List[Dict[str, Any]]:
        """
        Get quick swap suggestions for busy days or specific criteria.
        
        Args:
            meal: Original meal
            user_preferences: User preferences
            swap_criteria: Criteria for swaps ("preparation_time", "cost", "availability")
            
        Returns:
            List of quick swap suggestions
        """
        try:
            suggestions = []
            meal_foods = meal.get("foods", [])
            
            for food in meal_foods:
                if swap_criteria == "preparation_time":
                    suggestion = self._get_quick_prep_alternative(food)
                elif swap_criteria == "cost":
                    suggestion = self._get_budget_alternative(food)
                elif swap_criteria == "availability":
                    suggestion = self._get_common_alternative(food)
                else:
                    suggestion = None
                
                if suggestion:
                    suggestions.append({
                        "original_food": food["name"],
                        "suggested_swap": suggestion["name"],
                        "reason": suggestion.get("swap_reason", ""),
                        "time_saved": suggestion.get("time_saved", ""),
                        "cost_difference": suggestion.get("cost_difference", ""),
                        "nutrition_impact": suggestion.get("nutrition_impact", "minimal")
                    })
            
            return suggestions
            
        except Exception as e:
            logger.error(f"Error getting quick swap suggestions: {str(e)}")
            return []
    
    def _calculate_nutrition_similarity(
        self,
        nutrition1: Dict[str, float],
        nutrition2: Dict[str, float]
    ) -> float:
        """Calculate similarity score between two nutrition profiles."""
        try:
            scores = []
            
            # Compare key nutrients
            for nutrient in ["calories", "protein", "carbs", "fats"]:
                val1 = nutrition1.get(nutrient, 0)
                val2 = nutrition2.get(nutrient, 0)
                
                if val1 == 0 and val2 == 0:
                    scores.append(1.0)
                elif val1 == 0 or val2 == 0:
                    scores.append(0.0)
                else:
                    difference = abs(val1 - val2) / max(val1, val2)
                    tolerance = self.calorie_tolerance if nutrient == "calories" else self.macro_tolerance
                    score = max(0, 1 - (difference / tolerance))
                    scores.append(score)
            
            return sum(scores) / len(scores)
            
        except Exception as e:
            logger.error(f"Error calculating nutrition similarity: {str(e)}")
            return 0.0
    
    def _calculate_category_compatibility(self, category1: str, category2: str) -> float:
        """Calculate compatibility score between food categories."""
        try:
            if category1 == category2:
                return 1.0
            
            # Check if categories are in same swap group
            for main_category, subcategories in self.swap_categories.items():
                for subcat_name, foods in subcategories.items():
                    food_names = [f["name"] for f in foods]
                    if category1 in food_names and category2 in food_names:
                        return 0.8
            
            # Check broader category compatibility
            compatible_groups = [
                ["meat", "poultry", "fish", "seafood"],
                ["vegetable", "leafy_green", "cruciferous"],
                ["grain", "cereal", "starchy"],
                ["dairy", "milk_product"]
            ]
            
            for group in compatible_groups:
                if category1 in group and category2 in group:
                    return 0.6
            
            return 0.2  # Low compatibility for different categories
            
        except Exception as e:
            logger.error(f"Error calculating category compatibility: {str(e)}")
            return 0.0
    
    def _calculate_preparation_similarity(
        self,
        food1: Dict[str, Any],
        food2: Dict[str, Any],
        context: Optional[Dict[str, Any]] = None
    ) -> float:
        """Calculate similarity in preparation requirements."""
        try:
            prep1 = food1.get("preparation_methods", [])
            prep2 = food2.get("preparation_methods", [])
            
            if not prep1 or not prep2:
                return 0.5  # Neutral if preparation info missing
            
            # Find common preparation methods
            common_methods = set(prep1) & set(prep2)
            total_methods = set(prep1) | set(prep2)
            
            if not total_methods:
                return 0.5
            
            similarity = len(common_methods) / len(total_methods)
            
            # Adjust for cooking time similarity
            time1 = food1.get("cooking_time", "")
            time2 = food2.get("cooking_time", "")
            
            if time1 and time2:
                time_similarity = self._compare_cooking_times(time1, time2)
                similarity = (similarity + time_similarity) / 2
            
            return similarity
            
        except Exception as e:
            logger.error(f"Error calculating preparation similarity: {str(e)}")
            return 0.5
    
    async def _get_user_preference_score(
        self,
        food: Dict[str, Any],
        user_id: Optional[str]
    ) -> float:
        """Get user preference score based on history."""
        try:
            if not user_id:
                return 0.5  # Neutral if no user ID
            
            # Query swap history for this food
            history_ref = self.db.collection(self.swap_history_collection)
            query = history_ref.where("user_id", "==", user_id).where("food_id", "==", food.get("food_id"))
            docs = await self._run_async_operation(query.get)
            
            if not docs:
                return 0.5  # Neutral if no history
            
            # Calculate preference based on acceptance/rejection ratio
            accepted = 0
            rejected = 0
            
            for doc in docs:
                data = doc.to_dict()
                if data.get("accepted", False):
                    accepted += 1
                else:
                    rejected += 1
            
            total = accepted + rejected
            if total == 0:
                return 0.5
            
            return accepted / total
            
        except Exception as e:
            logger.error(f"Error getting user preference score: {str(e)}")
            return 0.5
    
    def _generate_swap_reasons(
        self,
        original_food: Dict[str, Any],
        substitute_food: Dict[str, Any],
        compatibility_score: float
    ) -> List[str]:
        """Generate reasons why this food is a good substitute."""
        reasons = []
        
        try:
            # Nutritional reasons
            if compatibility_score > 0.8:
                reasons.append("Similar nutritional profile")
            
            # Category reasons
            if original_food.get("category") == substitute_food.get("category"):
                reasons.append("Same food category")
            
            # Preparation reasons
            orig_prep = original_food.get("preparation_methods", [])
            sub_prep = substitute_food.get("preparation_methods", [])
            
            if set(orig_prep) & set(sub_prep):
                reasons.append("Similar cooking methods")
            
            # Health benefits
            if "nutrient_dense" in substitute_food.get("tags", []):
                reasons.append("High in nutrients")
            
            if "low_calorie" in substitute_food.get("tags", []):
                reasons.append("Lower calorie option")
            
            return reasons
            
        except Exception as e:
            logger.error(f"Error generating swap reasons: {str(e)}")
            return ["Nutritionally compatible"]
    
    async def _generate_single_alternative(
        self,
        target_calories: float,
        target_macros: Dict[str, float],
        meal_type: str,
        available_foods: List[Dict[str, Any]],
        user_preferences: Dict[str, Any],
        exclude_ids: List[str]
    ) -> Optional[Dict[str, Any]]:
        """Generate a single meal alternative."""
        try:
            # Simple alternative generation - could be more sophisticated
            suitable_foods = [
                f for f in available_foods 
                if (f.get("food_id") not in exclude_ids and 
                    meal_type in f.get("meal_suitability", []) and
                    self._check_basic_compatibility(f, user_preferences))
            ]
            
            if len(suitable_foods) < 2:
                return None
            
            # Select 2-3 foods for the alternative
            selected_foods = suitable_foods[:3]
            portion_foods = []
            
            calories_per_food = target_calories / len(selected_foods)
            
            for food in selected_foods:
                portion_size = self._calculate_equivalent_portion(food, calories_per_food)
                
                portion_foods.append({
                    "food_id": food["food_id"],
                    "name": food["name"],
                    "quantity": portion_size,
                    "unit": "grams",
                    "calories": calories_per_food,
                    "macros": self._scale_nutrition(food, portion_size),
                    "category": food.get("category")
                })
            
            alternative = {
                "alternative_id": f"alt_{len(exclude_ids) + 1}",
                "foods": portion_foods,
                "actual_calories": sum(f["calories"] for f in portion_foods),
                "actual_macros": self._calculate_total_macros(portion_foods),
                "meal_type": meal_type,
                "alternative_score": 0.8  # Simple scoring
            }
            
            return alternative
            
        except Exception as e:
            logger.error(f"Error generating single alternative: {str(e)}")
            return None
    
    def _check_basic_compatibility(
        self,
        food: Dict[str, Any],
        user_preferences: Dict[str, Any]
    ) -> bool:
        """Check if food is compatible with user's basic preferences."""
        try:
            # Check diet type compatibility
            diet_type = user_preferences.get("diet_type", "vegetarian")
            food_compatibility = food.get("diet_compatibility", [])
            
            if diet_type not in food_compatibility:
                return False
            
            # Check allergies and restrictions
            restrictions = user_preferences.get("restrictions", [])
            food_tags = food.get("tags", [])
            
            if any(restriction in food_tags for restriction in restrictions):
                return False
            
            return True
            
        except Exception as e:
            logger.error(f"Error checking basic compatibility: {str(e)}")
            return False
    
    def _calculate_equivalent_portion(
        self,
        food: Dict[str, Any],
        target_calories: float
    ) -> float:
        """Calculate portion size to achieve target calories."""
        try:
            food_calories_per_100g = food.get("nutrition_per_100g", {}).get("calories", 100)
            if food_calories_per_100g == 0:
                return 100.0
            
            portion_grams = (target_calories / food_calories_per_100g) * 100
            return max(10.0, round(portion_grams, 1))  # Minimum 10g portion
            
        except Exception as e:
            logger.error(f"Error calculating equivalent portion: {str(e)}")
            return 100.0
    
    def _scale_nutrition(self, food: Dict[str, Any], portion_grams: float) -> Dict[str, float]:
        """Scale nutrition values for specific portion size."""
        try:
            nutrition_per_100g = food.get("nutrition_per_100g", {})
            scale_factor = portion_grams / 100
            
            return {
                "protein": round(nutrition_per_100g.get("protein", 0) * scale_factor, 1),
                "carbs": round(nutrition_per_100g.get("carbs", 0) * scale_factor, 1),
                "fats": round(nutrition_per_100g.get("fats", 0) * scale_factor, 1),
                "fiber": round(nutrition_per_100g.get("fiber", 0) * scale_factor, 1)
            }
        except:
            return {"protein": 0, "carbs": 0, "fats": 0, "fiber": 0}
    
    def _calculate_total_macros(self, foods: List[Dict[str, Any]]) -> Dict[str, float]:
        """Calculate total macros for a list of foods."""
        totals = {"protein": 0, "carbs": 0, "fats": 0, "fiber": 0}
        
        for food in foods:
            macros = food.get("macros", {})
            for macro in totals:
                totals[macro] += macros.get(macro, 0)
        
        return {k: round(v, 1) for k, v in totals.items()}
    
    def _validate_alternative(
        self,
        alternative: Dict[str, Any],
        target_calories: float,
        target_macros: Dict[str, float]
    ) -> bool:
        """Validate that alternative meets nutritional targets within tolerance."""
        try:
            actual_calories = alternative.get("actual_calories", 0)
            actual_macros = alternative.get("actual_macros", {})
            
            # Check calorie tolerance
            calorie_diff = abs(actual_calories - target_calories) / target_calories
            if calorie_diff > self.calorie_tolerance:
                return False
            
            # Check macro tolerance
            for macro in ["protein", "carbs", "fats"]:
                target_val = target_macros.get(macro, 0)
                actual_val = actual_macros.get(macro, 0)
                
                if target_val > 0:
                    macro_diff = abs(actual_val - target_val) / target_val
                    if macro_diff > self.macro_tolerance:
                        return False
            
            return True
            
        except Exception as e:
            logger.error(f"Error validating alternative: {str(e)}")
            return False
    
    async def _record_swap_history(
        self,
        user_id: str,
        original_food_id: str,
        new_food_id: str,
        swap_type: str
    ):
        """Record swap in user's history for learning preferences."""
        try:
            if not user_id:
                return
            
            swap_record = {
                "user_id": user_id,
                "original_food_id": original_food_id,
                "new_food_id": new_food_id,
                "swap_type": swap_type,
                "timestamp": datetime.utcnow(),
                "accepted": True  # Default to accepted, can be updated later
            }
            
            doc_ref = self.db.collection(self.swap_history_collection).document()
            await self._run_async_operation(doc_ref.set, swap_record)
            
        except Exception as e:
            logger.error(f"Error recording swap history: {str(e)}")
    
    def _get_quick_prep_alternative(self, food: Dict[str, Any]) -> Optional[Dict[str, Any]]:
        """Get quick preparation alternative for a food."""
        # Simple implementation - could be more sophisticated
        return {
            "name": f"Quick {food.get('name', 'alternative')}",
            "swap_reason": "Faster preparation time",
            "time_saved": "10-15 minutes",
            "nutrition_impact": "similar"
        }
    
    def _get_budget_alternative(self, food: Dict[str, Any]) -> Optional[Dict[str, Any]]:
        """Get budget-friendly alternative for a food."""
        return {
            "name": f"Budget {food.get('name', 'alternative')}",
            "swap_reason": "More cost-effective option",
            "cost_difference": "20-30% savings",
            "nutrition_impact": "comparable"
        }
    
    def _get_common_alternative(self, food: Dict[str, Any]) -> Optional[Dict[str, Any]]:
        """Get commonly available alternative for a food."""
        return {
            "name": f"Common {food.get('name', 'alternative')}",
            "swap_reason": "Widely available",
            "nutrition_impact": "similar"
        }
    
    def _compare_cooking_times(self, time1: str, time2: str) -> float:
        """Compare cooking times and return similarity score."""
        try:
            # Simple time comparison - could be more sophisticated
            if time1 == time2:
                return 1.0
            
            # Extract rough time categories
            if "quick" in time1.lower() and "quick" in time2.lower():
                return 0.8
            elif "medium" in time1.lower() and "medium" in time2.lower():
                return 0.8
            elif "long" in time1.lower() and "long" in time2.lower():
                return 0.8
            else:
                return 0.4
                
        except Exception as e:
            logger.error(f"Error comparing cooking times: {str(e)}")
            return 0.5


# Global service instance
meal_swap_engine = MealSwapEngineService()