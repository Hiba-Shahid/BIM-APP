"""
Food database seeding script.
Loads nutritional data from various sources into the food_items collection.
"""
import asyncio
import csv
import json
from datetime import datetime
from typing import List, Dict, Any
import structlog

from ..config import db
from ..models import FoodItemModel, NutritionModel, ServingSizeModel, FoodCategory, ServingUnit
from ..services import food_service
from ..utils.exceptions import DatabaseError, ValidationError

logger = structlog.get_logger()


class FoodDataSeeder:
    """Seed food database with nutritional information."""
    
    def __init__(self):
        self.food_service = food_service
        self.batch_size = 50
    
    async def seed_usda_foods(self, csv_file_path: str = None):
        """Seed foods from USDA data (CSV format)."""
        
        # Sample USDA foods data - in production, load from actual CSV file
        usda_foods = [
            {
                'name': 'Almonds, raw',
                'category': 'nuts_seeds',
                'calories': 579,
                'protein_g': 21.15,
                'carbohydrates_g': 21.55,
                'fiber_g': 12.5,
                'sugars_g': 4.35,
                'fat_g': 49.93,
                'saturated_fat_g': 3.802,
                'sodium_mg': 1,
                'potassium_mg': 733,
                'calcium_mg': 269,
                'iron_mg': 3.71,
                'vitamin_c_mg': 0,
                'vitamin_a_iu': 2
            },
            {
                'name': 'Broccoli, raw',
                'category': 'vegetables',
                'calories': 34,
                'protein_g': 2.82,
                'carbohydrates_g': 6.64,
                'fiber_g': 2.6,
                'sugars_g': 1.55,
                'fat_g': 0.37,
                'saturated_fat_g': 0.063,
                'sodium_mg': 33,
                'potassium_mg': 316,
                'calcium_mg': 47,
                'iron_mg': 0.73,
                'vitamin_c_mg': 89.2,
                'vitamin_a_iu': 623
            },
            {
                'name': 'Salmon, Atlantic, farmed, raw',
                'category': 'proteins',
                'calories': 208,
                'protein_g': 25.44,
                'carbohydrates_g': 0,
                'fiber_g': 0,
                'sugars_g': 0,
                'fat_g': 12.35,
                'saturated_fat_g': 3.05,
                'sodium_mg': 59,
                'potassium_mg': 363,
                'calcium_mg': 12,
                'iron_mg': 0.8,
                'vitamin_c_mg': 0,
                'vitamin_a_iu': 58
            },
            {
                'name': 'Rice, brown, long-grain, cooked',
                'category': 'grains',
                'calories': 111,
                'protein_g': 2.58,
                'carbohydrates_g': 22.96,
                'fiber_g': 1.8,
                'sugars_g': 0.35,
                'fat_g': 0.9,
                'saturated_fat_g': 0.178,
                'sodium_mg': 5,
                'potassium_mg': 43,
                'calcium_mg': 10,
                'iron_mg': 0.82,
                'vitamin_c_mg': 0,
                'vitamin_a_iu': 0
            },
            {
                'name': 'Milk, whole, 3.25% milkfat',
                'category': 'dairy',
                'calories': 61,
                'protein_g': 3.15,
                'carbohydrates_g': 4.78,
                'fiber_g': 0,
                'sugars_g': 5.05,
                'fat_g': 3.25,
                'saturated_fat_g': 1.865,
                'sodium_mg': 40,
                'potassium_mg': 132,
                'calcium_mg': 113,
                'iron_mg': 0.03,
                'vitamin_c_mg': 0,
                'vitamin_a_iu': 126
            }
        ]
        
        try:
            foods_created = 0
            
            for food_data in usda_foods:
                try:
                    # Create nutrition model
                    nutrition = NutritionModel(
                        calories=food_data['calories'],
                        protein_g=food_data['protein_g'],
                        carbohydrates_g=food_data['carbohydrates_g'],
                        fiber_g=food_data['fiber_g'],
                        sugars_g=food_data['sugars_g'],
                        fat_g=food_data['fat_g'],
                        saturated_fat_g=food_data['saturated_fat_g'],
                        sodium_mg=food_data['sodium_mg'],
                        potassium_mg=food_data['potassium_mg'],
                        calcium_mg=food_data['calcium_mg'],
                        iron_mg=food_data['iron_mg'],
                        vitamin_c_mg=food_data['vitamin_c_mg'],
                        vitamin_a_iu=food_data['vitamin_a_iu']
                    )
                    
                    # Create serving sizes based on food type
                    serving_sizes = self._generate_serving_sizes(food_data['category'])
                    
                    # Create food item
                    food_item = FoodItemModel(
                        food_id=self._generate_food_id(food_data['name']),
                        name=food_data['name'],
                        category=FoodCategory(food_data['category']),
                        nutrition_per_100g=nutrition,
                        serving_sizes=serving_sizes,
                        verified=True,
                        data_source='USDA',
                        created_at=datetime.utcnow(),
                        updated_at=datetime.utcnow()
                    )
                    
                    # Save to database
                    await self.food_service.create(food_item, doc_id=food_item.food_id)
                    foods_created += 1
                    
                    logger.info(f"Created USDA food: {food_data['name']}")
                
                except Exception as e:
                    logger.error(f"Error creating food {food_data['name']}: {str(e)}")
                    continue
            
            logger.info(f"Successfully created {foods_created} USDA foods")
            return foods_created
        
        except Exception as e:
            logger.error(f"Error seeding USDA foods: {str(e)}")
            raise DatabaseError(f"Failed to seed USDA foods: {str(e)}")
    
    async def seed_common_foods(self):
        """Seed common everyday foods."""
        
        common_foods = [
            # Fruits
            {
                'name': 'Orange, navel',
                'category': 'fruits',
                'calories': 47, 'protein_g': 0.94, 'carbohydrates_g': 11.75,
                'fiber_g': 2.4, 'sugars_g': 9.35, 'fat_g': 0.12
            },
            {
                'name': 'Strawberries, raw',
                'category': 'fruits', 
                'calories': 32, 'protein_g': 0.67, 'carbohydrates_g': 7.68,
                'fiber_g': 2.0, 'sugars_g': 4.89, 'fat_g': 0.3
            },
            
            # Vegetables
            {
                'name': 'Spinach, raw',
                'category': 'vegetables',
                'calories': 23, 'protein_g': 2.86, 'carbohydrates_g': 3.63,
                'fiber_g': 2.2, 'sugars_g': 0.42, 'fat_g': 0.39
            },
            {
                'name': 'Sweet potato, baked',
                'category': 'vegetables',
                'calories': 90, 'protein_g': 2.01, 'carbohydrates_g': 20.71,
                'fiber_g': 3.3, 'sugars_g': 6.8, 'fat_g': 0.15
            },
            
            # Grains
            {
                'name': 'Oats, rolled, dry',
                'category': 'grains',
                'calories': 389, 'protein_g': 16.89, 'carbohydrates_g': 66.27,
                'fiber_g': 10.6, 'sugars_g': 0.99, 'fat_g': 6.9
            },
            {
                'name': 'Quinoa, cooked',
                'category': 'grains',
                'calories': 120, 'protein_g': 4.4, 'carbohydrates_g': 21.98,
                'fiber_g': 2.8, 'sugars_g': 0.87, 'fat_g': 1.92
            },
            
            # Proteins
            {
                'name': 'Eggs, whole, raw',
                'category': 'proteins',
                'calories': 155, 'protein_g': 13.06, 'carbohydrates_g': 1.12,
                'fiber_g': 0, 'sugars_g': 1.12, 'fat_g': 10.6
            },
            {
                'name': 'Greek yogurt, plain, nonfat',
                'category': 'dairy',
                'calories': 59, 'protein_g': 10.19, 'carbohydrates_g': 3.98,
                'fiber_g': 0, 'sugars_g': 3.98, 'fat_g': 0.39
            }
        ]
        
        try:
            foods_created = 0
            
            for food_data in common_foods:
                try:
                    # Create nutrition model
                    nutrition = NutritionModel(
                        calories=food_data['calories'],
                        protein_g=food_data['protein_g'],
                        carbohydrates_g=food_data['carbohydrates_g'],
                        fiber_g=food_data['fiber_g'],
                        sugars_g=food_data['sugars_g'],
                        fat_g=food_data['fat_g']
                    )
                    
                    # Create serving sizes
                    serving_sizes = self._generate_serving_sizes(food_data['category'])
                    
                    # Create food item
                    food_item = FoodItemModel(
                        food_id=self._generate_food_id(food_data['name']),
                        name=food_data['name'],
                        category=FoodCategory(food_data['category']),
                        nutrition_per_100g=nutrition,
                        serving_sizes=serving_sizes,
                        verified=True,
                        data_source='manual_entry',
                        created_at=datetime.utcnow(),
                        updated_at=datetime.utcnow()
                    )
                    
                    # Save to database
                    await self.food_service.create(food_item, doc_id=food_item.food_id)
                    foods_created += 1
                    
                    logger.info(f"Created common food: {food_data['name']}")
                
                except Exception as e:
                    logger.error(f"Error creating food {food_data['name']}: {str(e)}")
                    continue
            
            logger.info(f"Successfully created {foods_created} common foods")
            return foods_created
        
        except Exception as e:
            logger.error(f"Error seeding common foods: {str(e)}")
            raise DatabaseError(f"Failed to seed common foods: {str(e)}")
    
    def _generate_serving_sizes(self, category: str) -> List[ServingSizeModel]:
        """Generate appropriate serving sizes based on food category."""
        
        serving_templates = {
            'fruits': [
                ServingSizeModel(unit=ServingUnit.PIECES, amount=1, grams=150, description="1 medium piece"),
                ServingSizeModel(unit=ServingUnit.CUPS, amount=1, grams=150, description="1 cup chopped")
            ],
            'vegetables': [
                ServingSizeModel(unit=ServingUnit.CUPS, amount=1, grams=100, description="1 cup raw"),
                ServingSizeModel(unit=ServingUnit.GRAMS, amount=85, grams=85, description="85g serving")
            ],
            'grains': [
                ServingSizeModel(unit=ServingUnit.CUPS, amount=1, grams=200, description="1 cup cooked"),
                ServingSizeModel(unit=ServingUnit.GRAMS, amount=45, grams=45, description="45g dry")
            ],
            'proteins': [
                ServingSizeModel(unit=ServingUnit.OUNCES, amount=3, grams=85, description="3 oz serving"),
                ServingSizeModel(unit=ServingUnit.GRAMS, amount=100, grams=100, description="100g portion")
            ],
            'dairy': [
                ServingSizeModel(unit=ServingUnit.CUPS, amount=1, grams=240, description="1 cup"),
                ServingSizeModel(unit=ServingUnit.MILLILITERS, amount=250, grams=250, description="250ml")
            ],
            'nuts_seeds': [
                ServingSizeModel(unit=ServingUnit.OUNCES, amount=1, grams=28, description="1 oz (small handful)"),
                ServingSizeModel(unit=ServingUnit.TABLESPOONS, amount=2, grams=30, description="2 tablespoons")
            ]
        }
        
        return serving_templates.get(category, [
            ServingSizeModel(unit=ServingUnit.GRAMS, amount=100, grams=100, description="100g serving")
        ])
    
    def _generate_food_id(self, name: str) -> str:
        """Generate food ID from name."""
        import re
        
        # Convert to lowercase and replace spaces/special chars with underscores
        food_id = name.lower()
        food_id = re.sub(r'[^a-z0-9\s]', '', food_id)  # Remove special chars
        food_id = re.sub(r'\s+', '_', food_id)  # Replace spaces with underscores
        
        # Truncate if too long
        if len(food_id) > 50:
            food_id = food_id[:50]
        
        return food_id.strip('_')


async def seed_food_database():
    """Main function to seed the food database."""
    
    logger.info("Starting food database seeding...")
    
    try:
        seeder = FoodDataSeeder()
        
        # Seed USDA foods
        logger.info("Seeding USDA foods...")
        usda_count = await seeder.seed_usda_foods()
        
        # Seed common foods
        logger.info("Seeding common foods...")
        common_count = await seeder.seed_common_foods()
        
        total_foods = usda_count + common_count
        
        logger.info(f"Food database seeding completed!")
        logger.info(f"Total foods created: {total_foods}")
        logger.info(f"USDA foods: {usda_count}")
        logger.info(f"Common foods: {common_count}")
        
        return total_foods
        
    except Exception as e:
        logger.error(f"Food database seeding failed: {str(e)}")
        raise DatabaseError(f"Failed to seed food database: {str(e)}")


if __name__ == "__main__":
    # Run the seeding
    asyncio.run(seed_food_database())