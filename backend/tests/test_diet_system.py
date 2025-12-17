"""
Test Suite for Diet Recommendation System

Comprehensive tests for all diet system components including
unit tests, integration tests, and API endpoint tests.
"""

import pytest
import asyncio
import json
from datetime import datetime, timedelta
from unittest.mock import Mock, patch, AsyncMock
from fastapi.testclient import TestClient
from fastapi import FastAPI

# Import diet system components
from backend.services.diet_engine import DietEngine
from backend.services.nutrition_calculator import NutritionCalculator
from backend.services.weather_diet_rules import WeatherDietRules
from backend.services.meal_swap_engine import MealSwapEngine
from backend.utils.diet_utils import DietAnalytics, FoodSearchUtility, NutritionAnalyzer
from backend.models.diet_models import (
    DietRecommendationRequest, UserDietaryProfile, WeatherContext
)

# Test configuration
TEST_USER_PROFILE = {
    "user_id": "test_user_123",
    "weight": 70,
    "height": 170,
    "age": 30,
    "gender": "female",
    "activity_level": "moderate",
    "goal": "maintenance",
    "diet_type": "vegetarian",
    "country": "india",
    "location": "mumbai",
    "restrictions": []
}

TEST_WEATHER_DATA = {
    "temperature": 28,
    "humidity": 65,
    "condition": "hot",
    "season": "summer"
}

SAMPLE_FOOD_ITEM = {
    "name": "Brown Rice",
    "local_names": ["भूरे चावल", "Brown Rice"],
    "category": "grains",
    "nutrition_per_100g": {
        "calories": 111,
        "protein": 2.6,
        "carbs": 23,
        "fats": 0.9,
        "fiber": 1.8,
        "sodium": 5,
        "sugar": 0.4
    },
    "diet_compatibility": ["vegetarian", "vegan", "gluten-free"],
    "meal_suitability": ["lunch", "dinner"],
    "prep_time_minutes": 25,
    "popularity_score": 85
}


class TestNutritionCalculator:
    """Test nutrition calculation service."""
    
    def setup_method(self):
        self.nutrition_calc = NutritionCalculator()
    
    def test_bmr_calculation_female(self):
        """Test BMR calculation for female."""
        bmr = self.nutrition_calc.calculate_bmr(70, 170, 30, "female")
        expected_bmr = 88.362 + (13.397 * 70) + (4.799 * 170) - (5.677 * 30) - 161
        assert abs(bmr - expected_bmr) < 1, f"BMR calculation incorrect: {bmr} vs {expected_bmr}"
    
    def test_bmr_calculation_male(self):
        """Test BMR calculation for male."""
        bmr = self.nutrition_calc.calculate_bmr(80, 180, 25, "male")
        expected_bmr = 88.362 + (13.397 * 80) + (4.799 * 180) - (5.677 * 25)
        assert abs(bmr - expected_bmr) < 1, f"BMR calculation incorrect: {bmr} vs {expected_bmr}"
    
    def test_tdee_calculation(self):
        """Test TDEE calculation with activity levels."""
        bmr = 1500
        
        # Test different activity levels
        sedentary_tdee = self.nutrition_calc.calculate_tdee(bmr, "sedentary")
        assert sedentary_tdee == bmr * 1.2
        
        moderate_tdee = self.nutrition_calc.calculate_tdee(bmr, "moderate")
        assert moderate_tdee == bmr * 1.55
        
        active_tdee = self.nutrition_calc.calculate_tdee(bmr, "very_active")
        assert active_tdee == bmr * 1.725
    
    def test_macronutrient_distribution(self):
        """Test macronutrient distribution calculation."""
        calories = 2000
        
        # Test balanced distribution
        macros = self.nutrition_calc.calculate_macronutrient_distribution(calories, "balanced")
        
        assert "protein" in macros
        assert "carbs" in macros
        assert "fats" in macros
        
        # Check that macros sum to approximately total calories
        total_macro_calories = (macros["protein"] * 4) + (macros["carbs"] * 4) + (macros["fats"] * 9)
        assert abs(total_macro_calories - calories) < 50
        
        # Test high protein distribution
        high_protein_macros = self.nutrition_calc.calculate_macronutrient_distribution(
            calories, "high_protein"
        )
        assert high_protein_macros["protein"] > macros["protein"]
    
    def test_calorie_adjustment_for_goal(self):
        """Test calorie adjustment based on fitness goals."""
        tdee = 2000
        
        # Weight loss should reduce calories
        weight_loss_calories = self.nutrition_calc.adjust_calories_for_goal(tdee, "weight_loss")
        assert weight_loss_calories < tdee
        
        # Weight gain should increase calories
        weight_gain_calories = self.nutrition_calc.adjust_calories_for_goal(tdee, "weight_gain")
        assert weight_gain_calories > tdee
        
        # Maintenance should keep calories same
        maintenance_calories = self.nutrition_calc.adjust_calories_for_goal(tdee, "maintenance")
        assert maintenance_calories == tdee


class TestWeatherDietRules:
    """Test weather-based diet modifications."""
    
    def setup_method(self):
        self.weather_rules = WeatherDietRules()
    
    def test_hot_weather_modifications(self):
        """Test food modifications for hot weather."""
        hot_weather = {"temperature": 35, "condition": "hot"}
        
        foods = [
            {"name": "Hot Soup", "temperature_preference": "hot"},
            {"name": "Ice Cream", "temperature_preference": "cold"},
            {"name": "Salad", "temperature_preference": "cold"}
        ]
        
        modified_foods = self.weather_rules.apply_weather_modifications(foods, hot_weather)
        
        # Should prefer cold foods in hot weather
        cold_foods = [f for f in modified_foods if f.get("temperature_preference") == "cold"]
        assert len(cold_foods) >= len([f for f in modified_foods if f.get("temperature_preference") == "hot"])
    
    def test_cold_weather_modifications(self):
        """Test food modifications for cold weather."""
        cold_weather = {"temperature": 10, "condition": "cold"}
        
        foods = [
            {"name": "Hot Soup", "temperature_preference": "hot"},
            {"name": "Ice Cream", "temperature_preference": "cold"},
            {"name": "Warm Tea", "temperature_preference": "hot"}
        ]
        
        modified_foods = self.weather_rules.apply_weather_modifications(foods, cold_weather)
        
        # Should prefer hot foods in cold weather
        hot_foods = [f for f in modified_foods if f.get("temperature_preference") == "hot"]
        assert len(hot_foods) >= len([f for f in modified_foods if f.get("temperature_preference") == "cold"])
    
    def test_rainy_weather_modifications(self):
        """Test food modifications for rainy weather."""
        rainy_weather = {"condition": "rainy", "humidity": 85}
        
        foods = [
            {"name": "Pakora", "weather_suitability": ["rainy"]},
            {"name": "Cold Salad", "weather_suitability": ["sunny"]},
            {"name": "Hot Tea", "weather_suitability": ["rainy", "cold"]}
        ]
        
        modified_foods = self.weather_rules.apply_weather_modifications(foods, rainy_weather)
        
        # Should prefer rainy weather suitable foods
        rainy_suitable = [f for f in modified_foods 
                         if "rainy" in f.get("weather_suitability", [])]
        assert len(rainy_suitable) > 0


class TestMealSwapEngine:
    """Test meal swap and alternatives engine."""
    
    def setup_method(self):
        self.swap_engine = MealSwapEngine()
    
    def test_food_compatibility_scoring(self):
        """Test compatibility scoring between foods."""
        original_food = {
            "name": "Chicken Breast",
            "category": "protein",
            "nutrition_per_100g": {"protein": 31, "calories": 165, "fats": 3.6},
            "diet_compatibility": ["non_vegetarian"]
        }
        
        alternative_food = {
            "name": "Paneer",
            "category": "protein", 
            "nutrition_per_100g": {"protein": 18, "calories": 265, "fats": 20},
            "diet_compatibility": ["vegetarian"]
        }
        
        user_profile = TEST_USER_PROFILE.copy()
        user_profile["diet_type"] = "vegetarian"
        
        compatibility_score = self.swap_engine._calculate_compatibility_score(
            original_food, alternative_food, user_profile
        )
        
        assert compatibility_score > 0.5  # Should be reasonably compatible
    
    @pytest.mark.asyncio
    async def test_find_food_substitutes(self):
        """Test finding food substitutes."""
        original_food = SAMPLE_FOOD_ITEM.copy()
        
        available_foods = [
            {
                "name": "White Rice",
                "category": "grains",
                "nutrition_per_100g": {"calories": 130, "protein": 2.7, "carbs": 28},
                "diet_compatibility": ["vegetarian"]
            },
            {
                "name": "Quinoa",
                "category": "grains", 
                "nutrition_per_100g": {"calories": 120, "protein": 4.4, "carbs": 22},
                "diet_compatibility": ["vegetarian", "gluten-free"]
            }
        ]
        
        substitutes = await self.swap_engine.find_food_substitutes(
            original_food, available_foods, TEST_USER_PROFILE, num_alternatives=2
        )
        
        assert len(substitutes) > 0
        assert all(sub["category"] == "grains" for sub in substitutes)


class TestDietEngine:
    """Test main diet engine functionality."""
    
    def setup_method(self):
        # Mock Firebase database
        self.mock_db = Mock()
        self.diet_engine = DietEngine()
        self.diet_engine.db = self.mock_db
    
    @pytest.mark.asyncio
    async def test_meal_plan_generation_structure(self):
        """Test that meal plan has correct structure."""
        with patch.object(self.diet_engine, '_get_country_food_database') as mock_foods, \
             patch.object(self.diet_engine, '_get_current_weather') as mock_weather, \
             patch.object(self.diet_engine, '_run_async_operation') as mock_async:
            
            # Mock data
            mock_foods.return_value = {
                "food_categories": {
                    "grains": [SAMPLE_FOOD_ITEM],
                    "vegetables": [{
                        "name": "Spinach",
                        "nutrition_per_100g": {"calories": 23, "protein": 2.9},
                        "diet_compatibility": ["vegetarian"]
                    }]
                }
            }
            mock_weather.return_value = TEST_WEATHER_DATA
            mock_async.return_value = Mock()
            
            plan = await self.diet_engine.generate_diet_plan(
                "test_user", TEST_USER_PROFILE, 3, {}
            )
            
            # Verify plan structure
            assert "plan_id" in plan
            assert "daily_plans" in plan
            assert "nutrition_summary" in plan
            assert "shopping_list" in plan
            
            # Verify daily plans
            assert len(plan["daily_plans"]) == 3
            for daily_plan in plan["daily_plans"]:
                assert "day" in daily_plan
                assert "meals" in daily_plan
                assert "daily_nutrition" in daily_plan


class TestFoodSearchUtility:
    """Test food search utility."""
    
    def setup_method(self):
        self.search_utility = FoodSearchUtility()
    
    @pytest.mark.asyncio
    async def test_text_search_functionality(self):
        """Test text search across food names and attributes."""
        foods = [
            {
                "name": "Brown Rice",
                "local_names": ["भूरे चावल"],
                "category": "grains",
                "tags": ["whole grain", "healthy"]
            },
            {
                "name": "White Rice", 
                "local_names": ["सफेद चावल"],
                "category": "grains",
                "tags": ["refined"]
            },
            {
                "name": "Quinoa",
                "local_names": ["क्विनोआ"],
                "category": "grains",
                "tags": ["superfood", "protein"]
            }
        ]
        
        with patch.object(self.search_utility, '_get_cached_foods') as mock_cache:
            mock_cache.return_value = {"food_categories": {"grains": foods}}
            
            # Test search for "rice"
            results = await self.search_utility.search_foods_advanced("rice", {}, "india")
            rice_results = [r for r in results if "rice" in r["name"].lower()]
            assert len(rice_results) >= 2
            
            # Test search for "protein" in tags
            protein_results = await self.search_utility.search_foods_advanced("protein", {}, "india")
            assert len(protein_results) >= 1
            assert any("protein" in r.get("tags", []) for r in protein_results)
    
    @pytest.mark.asyncio
    async def test_advanced_filters(self):
        """Test advanced filtering functionality."""
        foods = [
            {
                "name": "Paneer",
                "category": "protein",
                "diet_compatibility": ["vegetarian"],
                "meal_suitability": ["lunch", "dinner"],
                "nutrition_per_100g": {"calories": 265, "protein": 18}
            },
            {
                "name": "Chicken",
                "category": "protein", 
                "diet_compatibility": ["non_vegetarian"],
                "meal_suitability": ["lunch", "dinner"],
                "nutrition_per_100g": {"calories": 165, "protein": 31}
            }
        ]
        
        with patch.object(self.search_utility, '_get_cached_foods') as mock_cache:
            mock_cache.return_value = {"food_categories": {"protein": foods}}
            
            # Test vegetarian filter
            veg_results = await self.search_utility.search_foods_advanced(
                "", {"diet_type": "vegetarian"}, "india"
            )
            assert all("vegetarian" in r.get("diet_compatibility", []) for r in veg_results)
            
            # Test meal type filter
            lunch_results = await self.search_utility.search_foods_advanced(
                "", {"meal_type": "lunch"}, "india"
            )
            assert all("lunch" in r.get("meal_suitability", []) for r in lunch_results)


class TestNutritionAnalyzer:
    """Test nutrition analyzer utility."""
    
    def test_meal_nutrition_analysis(self):
        """Test comprehensive meal nutrition analysis."""
        test_meal = {
            "meal_type": "lunch",
            "foods": [
                {
                    "name": "Brown Rice",
                    "quantity": 150,
                    "nutrition_per_100g": {
                        "calories": 111, "protein": 2.6, "carbs": 23, 
                        "fats": 0.9, "fiber": 1.8, "sodium": 5
                    }
                },
                {
                    "name": "Dal",
                    "quantity": 100,
                    "nutrition_per_100g": {
                        "calories": 116, "protein": 9, "carbs": 20,
                        "fats": 0.4, "fiber": 8, "sodium": 6
                    }
                }
            ]
        }
        
        analysis = NutritionAnalyzer.analyze_meal_nutrition(test_meal)
        
        # Verify analysis structure
        assert "total_nutrition" in analysis
        assert "nutrition_scores" in analysis
        assert "recommendations" in analysis
        assert "health_rating" in analysis
        
        # Check nutrition calculations
        total_nutrition = analysis["total_nutrition"]
        expected_calories = (111 * 1.5) + (116 * 1.0)  # Scaled by quantity
        assert abs(total_nutrition["calories"] - expected_calories) < 5
        
        # Check that scores are reasonable
        scores = analysis["nutrition_scores"]
        assert all(0 <= score <= 100 for score in scores.values())
    
    def test_nutrition_scoring(self):
        """Test nutrition quality scoring."""
        # High quality nutrition
        good_nutrition = {
            "calories": 500,
            "protein": 30,  # Good protein content
            "fiber": 12,    # Good fiber content
            "sugar": 5,     # Low sugar
            "sodium": 400   # Moderate sodium
        }
        
        scores = NutritionAnalyzer._calculate_nutrition_scores(good_nutrition)
        
        assert scores["protein"] > 70  # Should score high for protein
        assert scores["fiber"] > 70    # Should score high for fiber
        assert scores["sugar"] > 80    # Should score high for low sugar
        assert scores["overall"] > 60  # Overall should be good
    
    def test_health_rating_calculation(self):
        """Test health rating calculation."""
        # Mock nutrition with good overall score
        with patch.object(NutritionAnalyzer, '_calculate_nutrition_scores') as mock_scores:
            mock_scores.return_value = {"overall": 85}
            
            nutrition = {"calories": 500}
            rating = NutritionAnalyzer._calculate_health_rating(nutrition)
            
            assert rating["rating"] == "Excellent"
            assert rating["score"] == 85
            assert rating["color"] == "green"


class TestDietAnalytics:
    """Test diet analytics functionality."""
    
    def setup_method(self):
        self.analytics = DietAnalytics()
        self.analytics.db = Mock()
    
    @pytest.mark.asyncio
    async def test_adherence_calculation(self):
        """Test diet plan adherence calculation."""
        # Mock plan data
        mock_plan_doc = Mock()
        mock_plan_doc.exists = True
        mock_plan_doc.to_dict.return_value = {
            "daily_plans": [
                {"meals": [{"meal_type": "breakfast"}, {"meal_type": "lunch"}]},
                {"meals": [{"meal_type": "breakfast"}, {"meal_type": "lunch"}]}
            ],
            "nutrition_summary": {
                "daily_calories": 2000,
                "daily_macros": {"protein": 100, "carbs": 250, "fats": 67}
            }
        }
        
        # Mock meal logs
        mock_log_docs = [
            Mock(to_dict=lambda: {
                "actual_calories": 400,
                "actual_macros": {"protein": 20, "carbs": 50, "fats": 13},
                "logged_at": datetime.now()
            }),
            Mock(to_dict=lambda: {
                "actual_calories": 600, 
                "actual_macros": {"protein": 30, "carbs": 75, "fats": 20},
                "logged_at": datetime.now()
            })
        ]
        
        with patch.object(self.analytics, 'db') as mock_db:
            # Setup mock database responses
            mock_db.collection().document().get = AsyncMock(return_value=mock_plan_doc)
            mock_db.collection().where().where().get = AsyncMock(return_value=mock_log_docs)
            
            adherence = await self.analytics.calculate_plan_adherence("test_plan", "test_user")
            
            assert "completion_rate" in adherence
            assert "nutrition_adherence" in adherence
            assert "weekly_trends" in adherence
            assert adherence["completed_meals"] == 2
            assert adherence["total_planned_meals"] == 4


class TestDietAPIEndpoints:
    """Test diet API endpoints."""
    
    @pytest.fixture
    def test_app(self):
        """Create test FastAPI application."""
        from fastapi import FastAPI
        from backend.routes.diet_routes import router
        
        app = FastAPI()
        app.include_router(router)
        return app
    
    @pytest.fixture
    def test_client(self, test_app):
        """Create test client."""
        return TestClient(test_app)
    
    @pytest.fixture
    def mock_auth_user(self):
        """Mock authenticated user."""
        return {"uid": "test_user_123", "email": "test@example.com"}
    
    def test_diet_recommendation_request_validation(self):
        """Test diet recommendation request validation."""
        # Valid request
        valid_request = {
            "duration_days": 7,
            "excluded_foods": ["peanuts"],
            "meal_preferences": {"spice_level": "medium"},
            "custom_calorie_target": 2000
        }
        
        request_obj = DietRecommendationRequest(**valid_request)
        assert request_obj.duration_days == 7
        assert request_obj.excluded_foods == ["peanuts"]
        
        # Invalid request - duration too long
        with pytest.raises(ValueError):
            DietRecommendationRequest(duration_days=31)
    
    def test_user_dietary_profile_validation(self):
        """Test user dietary profile validation."""
        valid_profile = {
            "weight": 70.0,
            "height": 170.0, 
            "age": 30,
            "gender": "female",
            "activity_level": "moderate",
            "goal": "maintenance",
            "diet_type": "vegetarian",
            "country": "india"
        }
        
        profile_obj = UserDietaryProfile(**valid_profile)
        assert profile_obj.weight == 70.0
        assert profile_obj.gender == "female"
        
        # Invalid profile - negative weight
        with pytest.raises(ValueError):
            UserDietaryProfile(**{**valid_profile, "weight": -10})


# Integration test for complete diet recommendation flow
@pytest.mark.asyncio
async def test_complete_diet_recommendation_flow():
    """Test complete diet recommendation process end-to-end."""
    
    # Mock all external dependencies
    with patch('backend.services.diet_engine.DietEngine._get_country_food_database') as mock_foods, \
         patch('backend.services.diet_engine.DietEngine._get_current_weather') as mock_weather, \
         patch('backend.services.diet_engine.DietEngine._run_async_operation') as mock_async:
        
        # Setup mocks
        mock_foods.return_value = {
            "food_categories": {
                "grains": [SAMPLE_FOOD_ITEM],
                "protein": [{
                    "name": "Paneer",
                    "nutrition_per_100g": {"calories": 265, "protein": 18},
                    "diet_compatibility": ["vegetarian"]
                }]
            }
        }
        mock_weather.return_value = TEST_WEATHER_DATA
        mock_async.return_value = Mock()
        
        # Create diet engine
        diet_engine = DietEngine()
        diet_engine.db = Mock()
        
        # Generate meal plan
        plan = await diet_engine.generate_diet_plan(
            "test_user", TEST_USER_PROFILE, 3, {}
        )
        
        # Verify complete plan structure
        assert plan["plan_id"]
        assert len(plan["daily_plans"]) == 3
        assert plan["nutrition_summary"]
        assert plan["shopping_list"]
        
        # Verify each daily plan has required meals
        for daily_plan in plan["daily_plans"]:
            assert len(daily_plan["meals"]) >= 3  # breakfast, lunch, dinner
            
        print("✅ Complete diet recommendation flow test passed")


# Performance test
@pytest.mark.asyncio
async def test_diet_system_performance():
    """Test diet system performance with realistic load."""
    
    import time
    
    # Mock dependencies for performance test
    with patch('backend.services.diet_engine.DietEngine._get_country_food_database') as mock_foods, \
         patch('backend.services.diet_engine.DietEngine._run_async_operation') as mock_async:
        
        # Setup mocks with large food database
        large_food_db = {
            "food_categories": {
                f"category_{i}": [
                    {**SAMPLE_FOOD_ITEM, "name": f"Food_{j}"}
                    for j in range(50)  # 50 foods per category
                ]
                for i in range(10)  # 10 categories = 500 total foods
            }
        }
        mock_foods.return_value = large_food_db
        mock_async.return_value = Mock()
        
        diet_engine = DietEngine()
        diet_engine.db = Mock()
        
        # Test concurrent plan generation
        start_time = time.time()
        
        tasks = []
        for i in range(5):  # Generate 5 plans concurrently
            user_profile = TEST_USER_PROFILE.copy()
            user_profile["user_id"] = f"test_user_{i}"
            
            task = diet_engine.generate_diet_plan(
                f"test_user_{i}", user_profile, 7, {}
            )
            tasks.append(task)
        
        plans = await asyncio.gather(*tasks)
        
        end_time = time.time()
        total_time = end_time - start_time
        
        # Performance assertions
        assert len(plans) == 5
        assert total_time < 10.0  # Should complete within 10 seconds
        assert all(plan["plan_id"] for plan in plans)
        
        print(f"✅ Performance test passed: {len(plans)} plans in {total_time:.2f}s")


if __name__ == "__main__":
    # Run specific tests for development
    pytest.main([
        __file__,
        "-v",
        "--tb=short",
        "-x"  # Stop on first failure
    ])