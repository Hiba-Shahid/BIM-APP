"""
Diet System Utilities

Supporting utilities for diet recommendation system including
food search, nutrition analysis, and plan analytics.
"""

import asyncio
from datetime import datetime, timedelta
from typing import Dict, List, Any, Optional, Tuple
import math
import statistics
from collections import defaultdict

from structlog import get_logger
from services.diet_engine import diet_engine

logger = get_logger(__name__)


class DietAnalytics:
    """Analytics service for diet plan tracking and insights."""
    
    def __init__(self):
        self.db = diet_engine.db
        
    async def calculate_plan_adherence(self, plan_id: str, user_id: str) -> Dict[str, Any]:
        """
        Calculate detailed adherence metrics for a diet plan.
        
        Returns comprehensive adherence statistics including
        completion rates, nutrition adherence, and trends.
        """
        try:
            # Get plan data
            plan_ref = self.db.collection(diet_engine.diet_plans_collection).document(plan_id)
            plan_doc = await diet_engine._run_async_operation(plan_ref.get)
            
            if not plan_doc.exists:
                return {"error": "Plan not found"}
            
            plan_data = plan_doc.to_dict()
            
            # Get meal logs for this plan
            logs_query = (self.db.collection(diet_engine.meal_history_collection)
                         .where("plan_id", "==", plan_id)
                         .where("user_id", "==", user_id))
            
            log_docs = await diet_engine._run_async_operation(logs_query.get)
            meal_logs = [doc.to_dict() for doc in log_docs]
            
            # Calculate metrics
            total_planned_meals = 0
            for daily_plan in plan_data.get("daily_plans", []):
                total_planned_meals += len(daily_plan.get("meals", []))
            
            completed_meals = len(meal_logs)
            completion_rate = (completed_meals / total_planned_meals * 100) if total_planned_meals > 0 else 0
            
            # Calculate nutrition adherence
            nutrition_adherence = await self._calculate_nutrition_adherence(plan_data, meal_logs)
            
            # Calculate weekly trends
            weekly_trends = self._calculate_weekly_trends(meal_logs)
            
            # Calculate streak information
            current_streak, longest_streak = self._calculate_streaks(meal_logs)
            
            adherence_metrics = {
                "completion_rate": round(completion_rate, 1),
                "total_planned_meals": total_planned_meals,
                "completed_meals": completed_meals,
                "nutrition_adherence": nutrition_adherence,
                "weekly_trends": weekly_trends,
                "current_streak": current_streak,
                "longest_streak": longest_streak,
                "last_updated": datetime.utcnow()
            }
            
            logger.info(f"Adherence calculated for plan {plan_id}", metrics=adherence_metrics)
            
            return adherence_metrics
            
        except Exception as e:
            logger.error(f"Error calculating adherence: {str(e)}")
            return {"error": "Failed to calculate adherence"}
    
    async def _calculate_nutrition_adherence(self, plan_data: Dict, meal_logs: List[Dict]) -> Dict[str, Any]:
        """Calculate how well actual consumption matches planned nutrition."""
        if not meal_logs:
            return {"protein": 0, "carbs": 0, "fats": 0, "calories": 0, "overall": 0}
        
        # Get target nutrition from plan
        target_nutrition = plan_data.get("nutrition_summary", {})
        target_calories = target_nutrition.get("daily_calories", 0)
        target_macros = target_nutrition.get("daily_macros", {})
        
        # Calculate actual nutrition from logs
        actual_calories = []
        actual_macros = {"protein": [], "carbs": [], "fats": []}
        
        for log in meal_logs:
            log_calories = log.get("actual_calories", 0)
            log_macros = log.get("actual_macros", {})
            
            actual_calories.append(log_calories)
            for macro in actual_macros.keys():
                actual_macros[macro].append(log_macros.get(macro, 0))
        
        # Calculate adherence percentages
        avg_actual_calories = statistics.mean(actual_calories) if actual_calories else 0
        calorie_adherence = min(100, (avg_actual_calories / target_calories * 100)) if target_calories > 0 else 0
        
        macro_adherence = {}
        for macro in actual_macros.keys():
            avg_actual = statistics.mean(actual_macros[macro]) if actual_macros[macro] else 0
            target_value = target_macros.get(macro, 0)
            adherence = min(100, (avg_actual / target_value * 100)) if target_value > 0 else 0
            macro_adherence[macro] = round(adherence, 1)
        
        overall_adherence = statistics.mean([calorie_adherence] + list(macro_adherence.values()))
        
        return {
            "calories": round(calorie_adherence, 1),
            "protein": macro_adherence.get("protein", 0),
            "carbs": macro_adherence.get("carbs", 0),
            "fats": macro_adherence.get("fats", 0),
            "overall": round(overall_adherence, 1)
        }
    
    def _calculate_weekly_trends(self, meal_logs: List[Dict]) -> List[Dict]:
        """Calculate weekly completion trends."""
        if not meal_logs:
            return []
        
        # Group logs by week
        weekly_data = defaultdict(int)
        
        for log in meal_logs:
            logged_at = log.get("logged_at")
            if isinstance(logged_at, datetime):
                week_start = logged_at - timedelta(days=logged_at.weekday())
                week_key = week_start.strftime("%Y-%W")
                weekly_data[week_key] += 1
        
        # Convert to trend format
        trends = []
        for week, meal_count in sorted(weekly_data.items()):
            trends.append({
                "week": week,
                "meals_completed": meal_count,
                "completion_rate": min(100, (meal_count / 21 * 100))  # Assuming 3 meals/day * 7 days
            })
        
        return trends[-4:]  # Return last 4 weeks
    
    def _calculate_streaks(self, meal_logs: List[Dict]) -> Tuple[int, int]:
        """Calculate current and longest meal logging streaks."""
        if not meal_logs:
            return 0, 0
        
        # Sort logs by date
        sorted_logs = sorted(meal_logs, key=lambda x: x.get("logged_at", datetime.min))
        
        # Calculate streaks
        current_streak = 0
        longest_streak = 0
        temp_streak = 1
        
        current_date = datetime.utcnow().date()
        
        for i, log in enumerate(sorted_logs):
            if i == 0:
                continue
                
            prev_date = sorted_logs[i-1].get("logged_at", datetime.min).date()
            curr_date = log.get("logged_at", datetime.min).date()
            
            # Check if consecutive days
            if (curr_date - prev_date).days == 1:
                temp_streak += 1
            else:
                longest_streak = max(longest_streak, temp_streak)
                temp_streak = 1
            
            # Check for current streak
            if curr_date == current_date or (current_date - curr_date).days <= 1:
                current_streak = temp_streak
        
        longest_streak = max(longest_streak, temp_streak)
        
        return current_streak, longest_streak


class FoodSearchUtility:
    """Advanced food search and filtering utility."""
    
    def __init__(self):
        self.food_cache = {}
        
    async def search_foods_advanced(self, query: str, filters: Dict[str, Any], country: str = "india") -> List[Dict]:
        """
        Advanced food search with multiple filter criteria.
        
        Supports semantic search, nutrition filtering, and
        cultural food preferences.
        """
        try:
            # Get food database
            foods_data = self._get_cached_foods(country)
            if not foods_data:
                foods_data = diet_engine._get_country_food_database(country)
                self.food_cache[country] = foods_data
            
            all_foods = []
            for category, foods in foods_data.get("food_categories", {}).items():
                for food in foods:
                    food["category"] = category
                all_foods.append(food)
            
            # Apply text search
            text_filtered = self._apply_text_search(all_foods, query)
            
            # Apply filters
            filtered_foods = self._apply_advanced_filters(text_filtered, filters)
            
            # Sort by relevance
            scored_foods = self._score_search_results(filtered_foods, query, filters)
            
            return scored_foods
            
        except Exception as e:
            logger.error(f"Advanced food search error: {str(e)}")
            return []
    
    def _get_cached_foods(self, country: str) -> Optional[Dict]:
        """Get cached food data for country."""
        return self.food_cache.get(country)
    
    def _apply_text_search(self, foods: List[Dict], query: str) -> List[Dict]:
        """Apply text-based search across food names and attributes."""
        if not query:
            return foods
        
        query_lower = query.lower()
        matching_foods = []
        
        for food in foods:
            # Search in multiple fields
            searchable_text = " ".join([
                food.get("name", ""),
                " ".join(food.get("local_names", [])),
                " ".join(food.get("tags", [])),
                food.get("category", ""),
                food.get("description", "")
            ]).lower()
            
            # Calculate match score
            match_score = 0
            query_words = query_lower.split()
            
            for word in query_words:
                if word in searchable_text:
                    match_score += 1
                    # Boost score for exact name matches
                    if word in food.get("name", "").lower():
                        match_score += 2
            
            if match_score > 0:
                food["search_score"] = match_score
                matching_foods.append(food)
        
        return matching_foods
    
    def _apply_advanced_filters(self, foods: List[Dict], filters: Dict[str, Any]) -> List[Dict]:
        """Apply advanced filtering criteria."""
        filtered = foods
        
        # Diet type filter
        if filters.get("diet_type"):
            filtered = [f for f in filtered 
                       if filters["diet_type"] in f.get("diet_compatibility", [])]
        
        # Meal type filter
        if filters.get("meal_type"):
            filtered = [f for f in filtered 
                       if filters["meal_type"] in f.get("meal_suitability", [])]
        
        # Category filter
        if filters.get("category"):
            filtered = [f for f in filtered 
                       if f.get("category") == filters["category"]]
        
        # Nutrition filters
        nutrition_filters = filters.get("nutrition", {})
        if nutrition_filters:
            filtered = self._apply_nutrition_filters(filtered, nutrition_filters)
        
        # Allergen exclusion
        excluded_allergens = filters.get("exclude_allergens", [])
        if excluded_allergens:
            filtered = [f for f in filtered 
                       if not any(allergen in f.get("allergens", []) 
                                 for allergen in excluded_allergens)]
        
        # Preparation time filter
        max_prep_time = filters.get("max_prep_time")
        if max_prep_time:
            filtered = [f for f in filtered 
                       if f.get("prep_time_minutes", 0) <= max_prep_time]
        
        return filtered
    
    def _apply_nutrition_filters(self, foods: List[Dict], nutrition_filters: Dict) -> List[Dict]:
        """Apply nutrition-based filters."""
        filtered = []
        
        for food in foods:
            nutrition = food.get("nutrition_per_100g", {})
            include_food = True
            
            # Calorie range
            if "min_calories" in nutrition_filters:
                if nutrition.get("calories", 0) < nutrition_filters["min_calories"]:
                    include_food = False
            
            if "max_calories" in nutrition_filters:
                if nutrition.get("calories", 0) > nutrition_filters["max_calories"]:
                    include_food = False
            
            # Protein content
            if "min_protein" in nutrition_filters:
                if nutrition.get("protein", 0) < nutrition_filters["min_protein"]:
                    include_food = False
            
            # Low/high fat filters
            if nutrition_filters.get("low_fat"):
                if nutrition.get("fats", 0) > 5:  # Low fat threshold
                    include_food = False
            
            if nutrition_filters.get("high_protein"):
                if nutrition.get("protein", 0) < 15:  # High protein threshold
                    include_food = False
            
            if include_food:
                filtered.append(food)
        
        return filtered
    
    def _score_search_results(self, foods: List[Dict], query: str, filters: Dict) -> List[Dict]:
        """Score and sort search results by relevance."""
        for food in foods:
            total_score = food.get("search_score", 0)
            
            # Boost popular foods
            total_score += food.get("popularity_score", 0) * 0.1
            
            # Boost foods matching user preferences
            if filters.get("preferred_categories"):
                if food.get("category") in filters["preferred_categories"]:
                    total_score += 5
            
            # Boost seasonal foods (placeholder logic)
            if food.get("seasonal", False):
                total_score += 2
            
            food["final_score"] = total_score
        
        # Sort by final score
        return sorted(foods, key=lambda x: x.get("final_score", 0), reverse=True)


class NutritionAnalyzer:
    """Advanced nutrition analysis and recommendations."""
    
    @staticmethod
    def analyze_meal_nutrition(meal: Dict[str, Any]) -> Dict[str, Any]:
        """
        Analyze comprehensive nutrition profile of a meal.
        
        Provides detailed breakdown including micronutrients,
        meal timing optimization, and health scores.
        """
        try:
            foods = meal.get("foods", [])
            total_nutrition = {
                "calories": 0,
                "protein": 0,
                "carbs": 0,
                "fats": 0,
                "fiber": 0,
                "sodium": 0,
                "sugar": 0,
                "vitamins": defaultdict(float),
                "minerals": defaultdict(float)
            }
            
            # Sum nutrition from all foods
            for food in foods:
                quantity = food.get("quantity", 100)
                nutrition = food.get("nutrition_per_100g", {})
                
                # Calculate scaled nutrition
                scale_factor = quantity / 100
                
                total_nutrition["calories"] += nutrition.get("calories", 0) * scale_factor
                total_nutrition["protein"] += nutrition.get("protein", 0) * scale_factor
                total_nutrition["carbs"] += nutrition.get("carbs", 0) * scale_factor
                total_nutrition["fats"] += nutrition.get("fats", 0) * scale_factor
                total_nutrition["fiber"] += nutrition.get("fiber", 0) * scale_factor
                total_nutrition["sodium"] += nutrition.get("sodium", 0) * scale_factor
                total_nutrition["sugar"] += nutrition.get("sugar", 0) * scale_factor
                
                # Add vitamins and minerals
                vitamins = nutrition.get("vitamins", {})
                for vitamin, amount in vitamins.items():
                    total_nutrition["vitamins"][vitamin] += amount * scale_factor
                
                minerals = nutrition.get("minerals", {})
                for mineral, amount in minerals.items():
                    total_nutrition["minerals"][mineral] += amount * scale_factor
            
            # Calculate nutrition scores
            nutrition_scores = NutritionAnalyzer._calculate_nutrition_scores(total_nutrition)
            
            # Generate recommendations
            recommendations = NutritionAnalyzer._generate_nutrition_recommendations(
                total_nutrition, meal.get("meal_type", "lunch")
            )
            
            analysis = {
                "total_nutrition": dict(total_nutrition),
                "nutrition_scores": nutrition_scores,
                "recommendations": recommendations,
                "health_rating": NutritionAnalyzer._calculate_health_rating(total_nutrition),
                "meal_timing_optimization": NutritionAnalyzer._analyze_meal_timing(
                    total_nutrition, meal.get("meal_type", "lunch")
                )
            }
            
            return analysis
            
        except Exception as e:
            logger.error(f"Nutrition analysis error: {str(e)}")
            return {"error": "Failed to analyze nutrition"}
    
    @staticmethod
    def _calculate_nutrition_scores(nutrition: Dict) -> Dict[str, float]:
        """Calculate nutrition quality scores."""
        scores = {}
        
        # Protein score (based on adequate protein content)
        protein_ratio = nutrition["protein"] / max(nutrition["calories"] / 4, 1)  # Protein calories / total calories
        scores["protein"] = min(100, protein_ratio * 100 * 4)  # Optimal around 25%
        
        # Fiber score
        fiber_per_1000_cal = (nutrition["fiber"] / max(nutrition["calories"], 1)) * 1000
        scores["fiber"] = min(100, fiber_per_1000_cal * 4)  # Target: 25g per 1000 calories
        
        # Sugar score (lower is better)
        sugar_ratio = nutrition["sugar"] / max(nutrition["calories"], 1)
        scores["sugar"] = max(0, 100 - (sugar_ratio * 400))  # Penalize high sugar
        
        # Sodium score (lower is better)
        sodium_per_1000_cal = (nutrition["sodium"] / max(nutrition["calories"], 1)) * 1000
        scores["sodium"] = max(0, 100 - (sodium_per_1000_cal / 10))  # Target: <1000mg per 1000 cal
        
        # Overall nutrition score
        scores["overall"] = statistics.mean(scores.values())
        
        return {key: round(value, 1) for key, value in scores.items()}
    
    @staticmethod
    def _generate_nutrition_recommendations(nutrition: Dict, meal_type: str) -> List[str]:
        """Generate personalized nutrition recommendations."""
        recommendations = []
        
        # Protein recommendations
        if nutrition["protein"] < 15:
            recommendations.append("Consider adding more protein-rich foods like legumes, lean meats, or dairy")
        
        # Fiber recommendations
        if nutrition["fiber"] < 5:
            recommendations.append("Add more fiber with whole grains, fruits, or vegetables")
        
        # Meal-specific recommendations
        if meal_type == "breakfast":
            if nutrition["protein"] < 20:
                recommendations.append("Include protein in breakfast for better satiety and energy")
        elif meal_type == "lunch":
            if nutrition["calories"] > 800:
                recommendations.append("Consider reducing portion sizes for a lighter lunch")
        elif meal_type == "dinner":
            if nutrition["carbs"] > 50:
                recommendations.append("Consider reducing carbs in dinner for better sleep")
        
        # Sodium recommendations
        if nutrition["sodium"] > 800:
            recommendations.append("High sodium content - consider reducing salt or processed foods")
        
        # Sugar recommendations
        if nutrition["sugar"] > 25:
            recommendations.append("High sugar content - consider reducing added sugars")
        
        return recommendations[:5]  # Limit to top 5 recommendations
    
    @staticmethod
    def _calculate_health_rating(nutrition: Dict) -> Dict[str, Any]:
        """Calculate overall health rating for the meal."""
        scores = NutritionAnalyzer._calculate_nutrition_scores(nutrition)
        
        overall_score = scores["overall"]
        
        if overall_score >= 80:
            rating = "Excellent"
            color = "green"
        elif overall_score >= 65:
            rating = "Good"
            color = "lightgreen"
        elif overall_score >= 50:
            rating = "Average"
            color = "yellow"
        else:
            rating = "Needs Improvement"
            color = "red"
        
        return {
            "score": overall_score,
            "rating": rating,
            "color": color,
            "description": f"This meal scores {overall_score:.0f}/100 for nutrition quality"
        }
    
    @staticmethod
    def _analyze_meal_timing(nutrition: Dict, meal_type: str) -> Dict[str, Any]:
        """Analyze meal timing and composition optimization."""
        timing_analysis = {
            "optimal_timing": "",
            "composition_notes": [],
            "energy_profile": ""
        }
        
        if meal_type == "breakfast":
            timing_analysis["optimal_timing"] = "Best consumed within 2 hours of waking"
            if nutrition["protein"] >= 20:
                timing_analysis["composition_notes"].append("Good protein content for morning energy")
            if nutrition["carbs"] >= 30:
                timing_analysis["composition_notes"].append("Adequate carbs for brain function")
            timing_analysis["energy_profile"] = "High energy, sustained release"
            
        elif meal_type == "lunch":
            timing_analysis["optimal_timing"] = "Midday meal, largest of the day"
            if nutrition["calories"] > 600:
                timing_analysis["composition_notes"].append("Substantial meal appropriate for lunch")
            timing_analysis["energy_profile"] = "Peak energy, balanced macros"
            
        elif meal_type == "dinner":
            timing_analysis["optimal_timing"] = "3 hours before bedtime for optimal digestion"
            if nutrition["carbs"] < 40:
                timing_analysis["composition_notes"].append("Lower carbs support better sleep")
            timing_analysis["energy_profile"] = "Moderate energy, easy digestion"
            
        return timing_analysis


# Initialize utility instances
diet_analytics = DietAnalytics()
food_search_utility = FoodSearchUtility()
nutrition_analyzer = NutritionAnalyzer()