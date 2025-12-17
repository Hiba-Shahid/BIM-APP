"""
Nutrition Service

Integrates with CalorieNinjas API to fetch nutritional information for foods.
"""

import os
from typing import Optional, Dict, List, Any
import httpx
from structlog import get_logger

from config.settings import get_settings
from models.food_image_model import NutritionData

logger = get_logger(__name__)
settings = get_settings()


class NutritionService:
    """Service for fetching nutritional information from CalorieNinjas API."""
    
    # CalorieNinjas API endpoints
    BASE_URL = "https://api.calorieninjas.com/v1"
    NUTRITION_ENDPOINT = f"{BASE_URL}/nutrition"
    
    # Default serving size for estimation
    DEFAULT_SERVING_GRAMS = 100
    
    def __init__(self):
        """Initialize Nutrition service."""
        self.api_key = os.getenv("CALORIENINJAS_API_KEY")
        
        if not self.api_key:
            logger.warning("CalorieNinjas API credentials not configured")
        else:
            logger.info("Nutrition service initialized with CalorieNinjas API")
    
    def _get_headers(self) -> Dict[str, str]:
        """Get API request headers."""
        return {
            "X-Api-Key": self.api_key or "",
            "Content-Type": "application/json"
        }
    
    async def get_nutrition_by_food_name(
        self,
        food_name: str,
        quantity: Optional[int] = 1,
        serving_unit: Optional[str] = None
    ) -> Optional[NutritionData]:
        """
        Get nutritional information for a food item by name using CalorieNinjas API.
        
        Args:
            food_name: Name of the food
            quantity: Quantity (default: 1)
            serving_unit: Unit of measurement (e.g., "serving", "cup", "gram")
            
        Returns:
            NutritionData object or None if not found
        """
        try:
            if not self.api_key:
                raise ValueError("CalorieNinjas API credentials not configured")
            
            # Prepare query - CalorieNinjas uses simple food names
            if serving_unit and serving_unit.lower() != "serving":
                query = f"{quantity} {serving_unit} {food_name}"
            else:
                # For "serving" or no unit, use the food name with quantity
                query = f"{quantity} {food_name}"
            
            logger.info("Fetching nutrition data from CalorieNinjas", query=query)
            
            async with httpx.AsyncClient() as client:
                response = await client.get(
                    self.NUTRITION_ENDPOINT,
                    headers=self._get_headers(),
                    params={"query": query},
                    timeout=10.0
                )
                
                response.raise_for_status()
                data = response.json()
            
            # CalorieNinjas returns an "items" array
            if not data or "items" not in data or len(data["items"]) == 0:
                logger.warning("No nutrition data found", food_name=food_name)
                return None
            
            # Take the first item (most relevant)
            food_data = data["items"][0]
            
            # CalorieNinjas provides data per 100g serving
            nutrition = NutritionData(
                food_name=food_data.get("name", food_name),
                serving_size=f"100g",
                serving_size_grams=100.0,
                calories=food_data.get("calories", 0.0),
                protein=food_data.get("protein_g", 0.0),
                carbs=food_data.get("carbohydrates_total_g", 0.0),
                fats=food_data.get("fat_total_g", 0.0),
                fiber=food_data.get("fiber_g"),
                sugar=food_data.get("sugar_g"),
                sodium=food_data.get("sodium_mg"),
                detailed_nutrients={
                    "saturated_fat": food_data.get("fat_saturated_g"),
                    "cholesterol": food_data.get("cholesterol_mg"),
                    "potassium": food_data.get("potassium_mg"),
                    # CalorieNinjas doesn't provide detailed vitamins/minerals
                    # These will be None
                    "vitamin_a": None,
                    "vitamin_c": None,
                    "calcium": None,
                    "iron": None
                }
            )
            
            # If quantity is not 1, adjust the values
            if quantity != 1:
                nutrition.calories *= quantity
                nutrition.protein *= quantity
                nutrition.carbs *= quantity
                nutrition.fats *= quantity
                if nutrition.fiber:
                    nutrition.fiber *= quantity
                if nutrition.sugar:
                    nutrition.sugar *= quantity
                if nutrition.sodium:
                    nutrition.sodium *= quantity
                nutrition.serving_size = f"{100 * quantity}g"
                nutrition.serving_size_grams = 100.0 * quantity
            
            logger.info(
                "Nutrition data retrieved",
                food_name=nutrition.food_name,
                calories=nutrition.calories
            )
            
            return nutrition
            
        except httpx.HTTPStatusError as e:
            logger.error(
                "CalorieNinjas API error",
                status_code=e.response.status_code,
                error=str(e)
            )
            return None
        except httpx.RequestError as e:
            logger.error("CalorieNinjas API request failed", error=str(e))
            return None
        except Exception as e:
            logger.error("Failed to fetch nutrition data", error=str(e))
            return None
    
    async def search_food(self, query: str, limit: int = 10) -> List[Dict[str, Any]]:
        """
        Search for food items. CalorieNinjas doesn't have a separate search endpoint,
        so we'll use the nutrition endpoint and return simplified results.
        
        Args:
            query: Search query
            limit: Maximum results to return (CalorieNinjas typically returns 1 result)
            
        Returns:
            List of matching food items
        """
        try:
            if not self.api_key:
                raise ValueError("CalorieNinjas API credentials not configured")
            
            async with httpx.AsyncClient() as client:
                response = await client.get(
                    self.NUTRITION_ENDPOINT,
                    headers=self._get_headers(),
                    params={"query": query},
                    timeout=10.0
                )
                
                response.raise_for_status()
                data = response.json()
            
            results = []
            
            # CalorieNinjas returns data in "items" array
            if "items" in data:
                for item in data["items"][:limit]:
                    results.append({
                        "name": item.get("name", query),
                        "type": "common",
                        "calories_per_100g": item.get("calories", 0),
                        "brand": None,  # CalorieNinjas doesn't provide brand info
                        "photo": None   # CalorieNinjas doesn't provide images
                    })
            
            logger.info("Food search complete", query=query, results_count=len(results))
            
            return results
            
        except Exception as e:
            logger.error("Food search failed", error=str(e))
            return []
    
    async def get_nutrition_by_nix_id(self, food_id: str) -> Optional[NutritionData]:
        """
        CalorieNinjas doesn't support item IDs, so we'll treat this as a food name search.
        This method is kept for compatibility with existing code.
        
        Args:
            food_id: Food identifier (treated as food name)
            
        Returns:
            NutritionData object or None
        """
        try:
            logger.info("Converting ID lookup to name search", food_id=food_id)
            # Treat the ID as a food name and search
            return await self.get_nutrition_by_food_name(food_id)
            
        except Exception as e:
            logger.error("Failed to fetch nutrition by ID", error=str(e), food_id=food_id)
            return None
    
    def estimate_serving_size(self, food_name: str) -> str:
        """
        Estimate a reasonable serving size for a food.
        
        Args:
            food_name: Name of the food
            
        Returns:
            Estimated serving size string
        """
        food_lower = food_name.lower()
        
        # Common serving size patterns
        if any(word in food_lower for word in ["apple", "banana", "orange", "fruit"]):
            return "1 medium"
        elif any(word in food_lower for word in ["chicken", "fish", "steak", "meat"]):
            return "100g"
        elif any(word in food_lower for word in ["rice", "pasta", "noodles"]):
            return "1 cup cooked"
        elif any(word in food_lower for word in ["salad", "vegetables"]):
            return "1 cup"
        elif any(word in food_lower for word in ["bread", "toast"]):
            return "1 slice"
        elif any(word in food_lower for word in ["milk", "juice", "coffee", "tea"]):
            return "1 cup (240ml)"
        else:
            return "1 serving"
    
    def normalize_to_100g(self, nutrition: NutritionData) -> NutritionData:
        """
        Normalize nutrition data to 100g serving.
        
        Args:
            nutrition: Original nutrition data
            
        Returns:
            Normalized nutrition data
        """
        if not nutrition.serving_size_grams or nutrition.serving_size_grams == 100:
            return nutrition
        
        ratio = 100 / nutrition.serving_size_grams
        
        return NutritionData(
            food_name=nutrition.food_name,
            serving_size="100g",
            serving_size_grams=100.0,
            calories=nutrition.calories * ratio,
            protein=nutrition.protein * ratio,
            carbs=nutrition.carbs * ratio,
            fats=nutrition.fats * ratio,
            fiber=nutrition.fiber * ratio if nutrition.fiber else None,
            sugar=nutrition.sugar * ratio if nutrition.sugar else None,
            sodium=nutrition.sodium * ratio if nutrition.sodium else None,
            detailed_nutrients=nutrition.detailed_nutrients
        )


# Singleton instance
_nutrition_service: Optional[NutritionService] = None


def get_nutrition_service() -> NutritionService:
    """Get nutrition service singleton instance."""
    global _nutrition_service
    if _nutrition_service is None:
        _nutrition_service = NutritionService()
    return _nutrition_service
