"""
Food item model for nutritional database.
"""
from datetime import datetime
from typing import Optional, List, Dict
from pydantic import BaseModel, Field, validator
from enum import Enum


class FoodCategory(str, Enum):
    """Food categories for organization."""
    FRUITS = "fruits"
    VEGETABLES = "vegetables"
    GRAINS = "grains"
    PROTEINS = "proteins"
    DAIRY = "dairy"
    NUTS_SEEDS = "nuts_seeds"
    OILS_FATS = "oils_fats"
    BEVERAGES = "beverages"
    SNACKS = "snacks"
    CONDIMENTS = "condiments"
    HERBS_SPICES = "herbs_spices"
    PREPARED_FOODS = "prepared_foods"
    SUPPLEMENTS = "supplements"


class ServingUnit(str, Enum):
    """Common serving units."""
    GRAMS = "g"
    OUNCES = "oz"
    CUPS = "cup"
    TABLESPOONS = "tbsp"
    TEASPOONS = "tsp"
    PIECES = "pieces"
    SLICES = "slices"
    MILLILITERS = "ml"
    FLUID_OUNCES = "fl_oz"


class NutritionModel(BaseModel):
    """Nutritional information per 100g serving."""
    
    # Basic macronutrients
    calories: float = Field(..., ge=0, description="Calories per 100g")
    protein_g: float = Field(..., ge=0, description="Protein in grams")
    carbohydrates_g: float = Field(..., ge=0, description="Total carbohydrates in grams")
    fiber_g: float = Field(default=0, ge=0, description="Dietary fiber in grams")
    sugars_g: float = Field(default=0, ge=0, description="Total sugars in grams")
    fat_g: float = Field(..., ge=0, description="Total fat in grams")
    saturated_fat_g: float = Field(default=0, ge=0, description="Saturated fat in grams")
    trans_fat_g: float = Field(default=0, ge=0, description="Trans fat in grams")
    
    # Micronutrients (optional)
    sodium_mg: Optional[float] = Field(None, ge=0, description="Sodium in milligrams")
    potassium_mg: Optional[float] = Field(None, ge=0, description="Potassium in milligrams")
    calcium_mg: Optional[float] = Field(None, ge=0, description="Calcium in milligrams")
    iron_mg: Optional[float] = Field(None, ge=0, description="Iron in milligrams")
    vitamin_c_mg: Optional[float] = Field(None, ge=0, description="Vitamin C in milligrams")
    vitamin_a_iu: Optional[float] = Field(None, ge=0, description="Vitamin A in IU")
    vitamin_d_iu: Optional[float] = Field(None, ge=0, description="Vitamin D in IU")
    vitamin_b12_mcg: Optional[float] = Field(None, ge=0, description="Vitamin B12 in micrograms")
    folate_mcg: Optional[float] = Field(None, ge=0, description="Folate in micrograms")
    
    # Additional nutrients
    cholesterol_mg: Optional[float] = Field(None, ge=0, description="Cholesterol in milligrams")
    monounsaturated_fat_g: Optional[float] = Field(None, ge=0, description="Monounsaturated fat in grams")
    polyunsaturated_fat_g: Optional[float] = Field(None, ge=0, description="Polyunsaturated fat in grams")
    
    @validator('sugars_g')
    def validate_sugars(cls, v, values):
        """Ensure sugars don't exceed total carbohydrates."""
        if 'carbohydrates_g' in values and v > values['carbohydrates_g']:
            raise ValueError('Sugars cannot exceed total carbohydrates')
        return v
    
    @validator('fiber_g')
    def validate_fiber(cls, v, values):
        """Ensure fiber doesn't exceed total carbohydrates."""
        if 'carbohydrates_g' in values and v > values['carbohydrates_g']:
            raise ValueError('Fiber cannot exceed total carbohydrates')
        return v


class ServingSizeModel(BaseModel):
    """Standard serving size information."""
    
    unit: ServingUnit = Field(..., description="Serving unit")
    amount: float = Field(..., gt=0, description="Amount per serving")
    grams: float = Field(..., gt=0, description="Equivalent weight in grams")
    description: Optional[str] = Field(None, description="Human-readable description")


class FoodItemModel(BaseModel):
    """Complete food item with nutritional information."""
    
    # Identification
    food_id: str = Field(..., description="Unique food identifier")
    name: str = Field(..., min_length=1, max_length=200, description="Food name")
    brand: Optional[str] = Field(None, max_length=100, description="Brand name (for packaged foods)")
    barcode: Optional[str] = Field(None, description="Product barcode")
    
    # Classification
    category: FoodCategory = Field(..., description="Food category")
    subcategory: Optional[str] = Field(None, description="More specific subcategory")
    
    # Description
    description: Optional[str] = Field(None, max_length=500, description="Food description")
    ingredients: Optional[List[str]] = Field(None, description="List of ingredients")
    allergens: Optional[List[str]] = Field(None, description="Common allergens present")
    
    # Nutritional information
    nutrition_per_100g: NutritionModel = Field(..., description="Nutrition facts per 100g")
    serving_sizes: List[ServingSizeModel] = Field(..., description="Common serving sizes")
    
    # Metadata
    verified: bool = Field(default=False, description="Whether nutrition data is verified")
    data_source: str = Field(..., description="Source of nutrition data")
    country_specific: Optional[str] = Field(None, description="Country-specific version")
    
    # Search and discovery
    search_terms: List[str] = Field(default_factory=list, description="Additional search keywords")
    tags: List[str] = Field(default_factory=list, description="Classification tags")
    
    # Timestamps
    created_at: datetime = Field(default_factory=datetime.utcnow, description="Creation timestamp")
    updated_at: datetime = Field(default_factory=datetime.utcnow, description="Last update timestamp")
    

class FoodCreateModel(BaseModel):
    """Model for creating new food items."""
    
    name: str
    category: FoodCategory
    nutrition_per_100g: NutritionModel
    serving_sizes: List[ServingSizeModel]
    brand: Optional[str] = None
    barcode: Optional[str] = None
    description: Optional[str] = None
    ingredients: Optional[List[str]] = None
    allergens: Optional[List[str]] = None
    data_source: str = "user_input"


class FoodUpdateModel(BaseModel):
    """Model for updating food items."""
    
    name: Optional[str] = None
    brand: Optional[str] = None
    description: Optional[str] = None
    category: Optional[FoodCategory] = None
    subcategory: Optional[str] = None
    nutrition_per_100g: Optional[NutritionModel] = None
    serving_sizes: Optional[List[ServingSizeModel]] = None
    ingredients: Optional[List[str]] = None
    allergens: Optional[List[str]] = None
    search_terms: Optional[List[str]] = None
    tags: Optional[List[str]] = None
    verified: Optional[bool] = None
    updated_at: datetime = Field(default_factory=datetime.utcnow)


class FoodSearchModel(BaseModel):
    """Model for food search requests."""
    
    query: str = Field(..., min_length=1, max_length=100, description="Search query")
    category: Optional[FoodCategory] = Field(None, description="Filter by category")
    verified_only: bool = Field(default=False, description="Only return verified foods")
    limit: int = Field(default=20, ge=1, le=100, description="Maximum results")
    offset: int = Field(default=0, ge=0, description="Results offset for pagination")