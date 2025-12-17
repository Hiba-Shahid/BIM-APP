"""
Food service for managing food items and nutritional database.
"""
from typing import List, Optional, Dict, Any
from datetime import datetime
import structlog

from services.base_service import BaseService
from models import (
    FoodItemModel, 
    FoodCreateModel, 
    FoodUpdateModel, 
    FoodSearchModel,
    FoodCategory
)
from utils.exceptions import NotFoundError, ValidationError

logger = structlog.get_logger()


class FoodService(BaseService):
    """Service for managing food items and nutritional database."""
    
    def get_collection_name(self) -> str:
        """Return the Firestore collection name."""
        return 'food_items'
    
    def get_model_class(self):
        """Return the Pydantic model class."""
        return FoodItemModel
    
    def _get_id_field_name(self) -> str:
        """Return the ID field name for food models."""
        return 'food_id'
    
    async def create_food_item(self, food_data: FoodCreateModel) -> FoodItemModel:
        """Create a new food item."""
        try:
            # Generate food ID if not provided
            food_id = self._generate_food_id(food_data.name, food_data.brand)
            
            # Create food model
            food_model = FoodItemModel(
                food_id=food_id,
                name=food_data.name,
                brand=food_data.brand,
                barcode=food_data.barcode,
                category=food_data.category,
                description=food_data.description,
                ingredients=food_data.ingredients,
                allergens=food_data.allergens,
                nutrition_per_100g=food_data.nutrition_per_100g,
                serving_sizes=food_data.serving_sizes,
                data_source=food_data.data_source,
                created_at=datetime.utcnow(),
                updated_at=datetime.utcnow()
            )
            
            # Generate search terms
            food_model.search_terms = self._generate_search_terms(food_model)
            
            # Save to Firestore
            await self.create(food_model, doc_id=food_id)
            
            logger.info(f"Created food item: {food_id}")
            return food_model
        
        except Exception as e:
            logger.error(f"Error creating food item: {str(e)}")
            raise ValidationError(f"Failed to create food item: {str(e)}")
    
    async def get_food_by_id(self, food_id: str) -> Optional[FoodItemModel]:
        """Get food item by ID."""
        return await self.get_by_id(food_id)
    
    async def get_food_by_barcode(self, barcode: str) -> Optional[FoodItemModel]:
        """Get food item by barcode."""
        try:
            foods = await self.query(filters=[('barcode', '==', barcode)])
            return foods[0] if foods else None
        except Exception as e:
            logger.error(f"Error getting food by barcode: {str(e)}")
            return None
    
    async def search_foods(self, search_request: FoodSearchModel) -> List[FoodItemModel]:
        """Search for food items."""
        try:
            filters = []
            
            # Add category filter if provided
            if search_request.category:
                filters.append(('category', '==', search_request.category.value))
            
            # Add verified filter if requested
            if search_request.verified_only:
                filters.append(('verified', '==', True))
            
            # For text search, we'll use a simple approach
            # Note: Firestore doesn't support full-text search natively
            # In production, consider using Algolia or Elasticsearch
            
            query_lower = search_request.query.lower()
            
            # Search by name (case-insensitive prefix match)
            name_results = await self.query(
                filters=filters + [
                    ('name', '>=', query_lower.title()),
                    ('name', '<=', query_lower.title() + '\uf8ff')
                ],
                limit=search_request.limit,
                offset=search_request.offset
            )
            
            # Search by search terms if no name matches
            if not name_results:
                # This is a simplified search - in production use proper search engine
                all_foods = await self.query(filters=filters, limit=200)
                term_results = []
                
                for food in all_foods:
                    # Check if query matches any search terms
                    search_terms = food.search_terms or []
                    if any(query_lower in term.lower() for term in search_terms):
                        term_results.append(food)
                
                # Apply pagination
                start_idx = search_request.offset
                end_idx = start_idx + search_request.limit
                name_results = term_results[start_idx:end_idx]
            
            logger.info(f"Search returned {len(name_results)} results", query=search_request.query)
            return name_results
        
        except Exception as e:
            logger.error(f"Error searching foods: {str(e)}")
            return []
    
    async def get_foods_by_category(self, category: FoodCategory, limit: int = 50) -> List[FoodItemModel]:
        """Get foods by category."""
        try:
            return await self.query(
                filters=[('category', '==', category.value)],
                order_by='name',
                limit=limit
            )
        except Exception as e:
            logger.error(f"Error getting foods by category: {str(e)}")
            return []
    
    async def get_verified_foods(self, limit: int = 100) -> List[FoodItemModel]:
        """Get verified food items."""
        try:
            return await self.query(
                filters=[('verified', '==', True)],
                order_by='name',
                limit=limit
            )
        except Exception as e:
            logger.error(f"Error getting verified foods: {str(e)}")
            return []
    
    async def update_food_item(self, food_id: str, updates: FoodUpdateModel) -> FoodItemModel:
        """Update food item."""
        try:
            # Convert update model to dict, excluding None values
            update_data = {k: v for k, v in updates.dict().items() if v is not None}
            
            # Update search terms if name or other searchable fields changed
            if any(field in update_data for field in ['name', 'brand', 'description']):
                # Get current food item to generate new search terms
                current_food = await self.get_food_by_id(food_id)
                if current_food:
                    # Create temporary model with updates to generate search terms
                    temp_data = current_food.dict()
                    temp_data.update(update_data)
                    temp_food = FoodItemModel(**temp_data)
                    update_data['search_terms'] = self._generate_search_terms(temp_food)
            
            # Update document
            success = await self.update(food_id, update_data)
            
            if not success:
                raise NotFoundError(f"Food item {food_id} not found")
            
            # Return updated food item
            updated_food = await self.get_food_by_id(food_id)
            if not updated_food:
                raise NotFoundError(f"Food item {food_id} not found after update")
            
            logger.info(f"Updated food item: {food_id}")
            return updated_food
        
        except NotFoundError:
            raise
        except Exception as e:
            logger.error(f"Error updating food item: {str(e)}")
            raise ValidationError(f"Failed to update food item: {str(e)}")
    
    async def delete_food_item(self, food_id: str) -> bool:
        """Delete food item."""
        try:
            await self.delete(food_id)
            logger.info(f"Deleted food item: {food_id}")
            return True
        except Exception as e:
            logger.error(f"Error deleting food item: {str(e)}")
            raise ValidationError(f"Failed to delete food item: {str(e)}")
    
    async def verify_food_item(self, food_id: str) -> FoodItemModel:
        """Mark food item as verified."""
        try:
            updates = {'verified': True, 'updated_at': datetime.utcnow()}
            return await self.update_food_item(food_id, FoodUpdateModel(**updates))
        except Exception as e:
            logger.error(f"Error verifying food item: {str(e)}")
            raise ValidationError(f"Failed to verify food item: {str(e)}")
    
    async def get_food_stats(self) -> Dict[str, Any]:
        """Get food database statistics."""
        try:
            total_foods = await self.count()
            verified_foods = await self.count(filters=[('verified', '==', True)])
            
            # Count by category
            category_counts = {}
            for category in FoodCategory:
                count = await self.count(filters=[('category', '==', category.value)])
                category_counts[category.value] = count
            
            return {
                'total_foods': total_foods,
                'verified_foods': verified_foods,
                'verification_rate': verified_foods / total_foods if total_foods > 0 else 0,
                'category_counts': category_counts
            }
        except Exception as e:
            logger.error(f"Error getting food stats: {str(e)}")
            return {}
    
    async def bulk_import_foods(self, foods: List[FoodCreateModel]) -> List[str]:
        """Import multiple food items in batch."""
        try:
            food_models = []
            food_ids = []
            
            for food_data in foods:
                food_id = self._generate_food_id(food_data.name, food_data.brand)
                
                food_model = FoodItemModel(
                    food_id=food_id,
                    name=food_data.name,
                    brand=food_data.brand,
                    barcode=food_data.barcode,
                    category=food_data.category,
                    description=food_data.description,
                    ingredients=food_data.ingredients,
                    allergens=food_data.allergens,
                    nutrition_per_100g=food_data.nutrition_per_100g,
                    serving_sizes=food_data.serving_sizes,
                    data_source=food_data.data_source,
                    verified=True if food_data.data_source in ['USDA', 'verified'] else False,
                    created_at=datetime.utcnow(),
                    updated_at=datetime.utcnow()
                )
                
                food_model.search_terms = self._generate_search_terms(food_model)
                food_models.append(food_model)
                food_ids.append(food_id)
            
            # Batch create
            created_ids = await self.batch_create(food_models, food_ids)
            
            logger.info(f"Bulk imported {len(created_ids)} food items")
            return created_ids
        
        except Exception as e:
            logger.error(f"Error bulk importing foods: {str(e)}")
            raise ValidationError(f"Failed to bulk import foods: {str(e)}")
    
    def _generate_food_id(self, name: str, brand: Optional[str] = None) -> str:
        """Generate a food ID from name and brand."""
        # Create a slug from name and brand
        import re
        
        slug_parts = [name.lower()]
        if brand:
            slug_parts.append(brand.lower())
        
        slug = '_'.join(slug_parts)
        # Remove special characters and replace spaces with underscores
        slug = re.sub(r'[^a-z0-9_\s]', '', slug)
        slug = re.sub(r'\s+', '_', slug)
        
        # Truncate if too long
        if len(slug) > 50:
            slug = slug[:50]
        
        return slug
    
    def _generate_search_terms(self, food: FoodItemModel) -> List[str]:
        """Generate search terms for a food item."""
        terms = []
        
        # Add name variations
        name_words = food.name.lower().split()
        terms.extend(name_words)
        terms.append(food.name.lower())
        
        # Add brand if available
        if food.brand:
            brand_words = food.brand.lower().split()
            terms.extend(brand_words)
            terms.append(food.brand.lower())
        
        # Add category
        terms.append(food.category.value)
        
        # Add any existing search terms
        if food.search_terms:
            terms.extend(food.search_terms)
        
        # Add ingredients if available
        if food.ingredients:
            for ingredient in food.ingredients:
                ingredient_words = ingredient.lower().split()
                terms.extend(ingredient_words)
        
        # Remove duplicates and empty strings
        terms = list(set(term.strip() for term in terms if term.strip()))
        
        return terms

# Global service instance
food_service = FoodService()
