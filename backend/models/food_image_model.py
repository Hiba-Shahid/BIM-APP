"""
Food Image Models

Data models for AI-powered food image recognition system.
Handles image storage, ML analysis, and nutritional information.
"""

from datetime import datetime
from typing import Optional, List, Dict, Any
from pydantic import BaseModel, Field, HttpUrl
from enum import Enum


class ImageStatus(str, Enum):
    """Status of food image processing."""
    UPLOADED = "uploaded"
    ANALYZING = "analyzing"
    COMPLETED = "completed"
    FAILED = "failed"


class MealType(str, Enum):
    """Type of meal."""
    BREAKFAST = "breakfast"
    LUNCH = "lunch"
    DINNER = "dinner"
    SNACK = "snack"
    OTHER = "other"


class DetectedFood(BaseModel):
    """Individual detected food item from ML analysis."""
    name: str = Field(..., description="Detected food name")
    confidence: float = Field(..., ge=0.0, le=1.0, description="Confidence score (0-1)")
    
    class Config:
        json_schema_extra = {
            "example": {
                "name": "Grilled Chicken Breast",
                "confidence": 0.92
            }
        }


class MLAnalysis(BaseModel):
    """Machine learning analysis results."""
    detected_foods: List[DetectedFood] = Field(default_factory=list, description="All detected food items")
    primary_food: Optional[str] = Field(None, description="Primary/most confident food item")
    confidence_score: float = Field(0.0, ge=0.0, le=1.0, description="Overall confidence score")
    labels: List[str] = Field(default_factory=list, description="All ML labels detected")
    analyzed_at: Optional[datetime] = Field(None, description="When analysis was completed")
    
    class Config:
        json_schema_extra = {
            "example": {
                "detected_foods": [
                    {"name": "Grilled Chicken", "confidence": 0.92},
                    {"name": "Chicken Breast", "confidence": 0.88}
                ],
                "primary_food": "Grilled Chicken Breast",
                "confidence_score": 0.92,
                "labels": ["chicken", "grilled", "meat", "protein"],
                "analyzed_at": "2025-11-20T10:30:00Z"
            }
        }


class NutritionData(BaseModel):
    """Nutritional information for detected food."""
    food_name: str = Field(..., description="Food name used for nutrition lookup")
    serving_size: str = Field(..., description="Serving size description")
    serving_size_grams: Optional[float] = Field(None, description="Serving size in grams")
    calories: float = Field(..., ge=0, description="Calories (kcal)")
    protein: float = Field(..., ge=0, description="Protein (grams)")
    carbs: float = Field(..., ge=0, description="Carbohydrates (grams)")
    fats: float = Field(..., ge=0, description="Total fat (grams)")
    fiber: Optional[float] = Field(None, ge=0, description="Dietary fiber (grams)")
    sugar: Optional[float] = Field(None, ge=0, description="Sugar (grams)")
    sodium: Optional[float] = Field(None, ge=0, description="Sodium (mg)")
    detailed_nutrients: Optional[Dict[str, Any]] = Field(None, description="Additional nutrient details")
    
    class Config:
        json_schema_extra = {
            "example": {
                "food_name": "Grilled Chicken Breast",
                "serving_size": "100g",
                "serving_size_grams": 100,
                "calories": 165,
                "protein": 31.0,
                "carbs": 0.0,
                "fats": 3.6,
                "fiber": 0.0,
                "sugar": 0.0,
                "sodium": 74
            }
        }


class UserCorrection(BaseModel):
    """User correction for incorrect food identification."""
    corrected_food_name: str = Field(..., description="Correct food name provided by user")
    corrected_at: datetime = Field(default_factory=datetime.utcnow, description="When correction was made")
    is_correct: bool = Field(True, description="User confirmed this is correct")
    original_prediction: Optional[str] = Field(None, description="Original ML prediction")
    
    class Config:
        json_schema_extra = {
            "example": {
                "corrected_food_name": "Burger",
                "corrected_at": "2025-11-20T10:35:00Z",
                "is_correct": True,
                "original_prediction": "Sandwich"
            }
        }


class FoodImageModel(BaseModel):
    """Complete food image document model."""
    image_id: str = Field(..., description="Unique image identifier")
    user_id: str = Field(..., description="User who uploaded the image")
    storage_path: str = Field(..., description="Firebase Storage path")
    public_url: Optional[str] = Field(None, description="Public URL for image access")
    thumbnail_url: Optional[str] = Field(None, description="Thumbnail URL")
    
    # Upload metadata
    uploaded_at: datetime = Field(default_factory=datetime.utcnow, description="Upload timestamp")
    file_size: int = Field(..., gt=0, description="File size in bytes")
    file_format: str = Field(..., description="Image format (jpg, png, etc.)")
    dimensions: Optional[Dict[str, int]] = Field(None, description="Image dimensions (width, height)")
    
    # Processing status
    status: ImageStatus = Field(ImageStatus.UPLOADED, description="Processing status")
    
    # Optional meal context
    meal_type: Optional[MealType] = Field(None, description="Type of meal")
    meal_timestamp: Optional[datetime] = Field(None, description="When meal was consumed")
    
    # ML Analysis results
    ml_analysis: Optional[MLAnalysis] = Field(None, description="ML analysis results")
    
    # Nutrition data
    nutrition_data: Optional[NutritionData] = Field(None, description="Nutritional information")
    
    # User correction
    user_correction: Optional[UserCorrection] = Field(None, description="User correction if applicable")
    
    # Processing metadata
    analyzed_at: Optional[datetime] = Field(None, description="When analysis completed")
    error_message: Optional[str] = Field(None, description="Error message if processing failed")
    
    class Config:
        json_schema_extra = {
            "example": {
                "image_id": "img_123abc",
                "user_id": "user_456def",
                "storage_path": "food_images/user_456def/2025-11-20_123456_abc.jpg",
                "public_url": "https://storage.googleapis.com/...",
                "thumbnail_url": "https://storage.googleapis.com/.../thumb",
                "uploaded_at": "2025-11-20T10:30:00Z",
                "file_size": 2048000,
                "file_format": "jpg",
                "dimensions": {"width": 1920, "height": 1080},
                "status": "completed",
                "meal_type": "lunch",
                "meal_timestamp": "2025-11-20T12:00:00Z"
            }
        }


class FoodImageCreateRequest(BaseModel):
    """Request model for creating a new food image entry."""
    user_id: str = Field(..., description="User ID from authentication")
    meal_type: Optional[MealType] = Field(None, description="Type of meal")
    meal_timestamp: Optional[datetime] = Field(None, description="When meal was consumed")
    
    class Config:
        json_schema_extra = {
            "example": {
                "user_id": "user_456def",
                "meal_type": "lunch",
                "meal_timestamp": "2025-11-20T12:00:00Z"
            }
        }


class FoodImageUploadResponse(BaseModel):
    """Response after successful image upload."""
    image_id: str = Field(..., description="Unique image identifier")
    upload_url: str = Field(..., description="Public URL of uploaded image")
    thumbnail_url: Optional[str] = Field(None, description="Thumbnail URL")
    analysis_status: ImageStatus = Field(..., description="Current analysis status")
    estimated_time: str = Field("2-5 seconds", description="Estimated processing time")
    
    class Config:
        json_schema_extra = {
            "example": {
                "image_id": "img_123abc",
                "upload_url": "https://storage.googleapis.com/...",
                "thumbnail_url": "https://storage.googleapis.com/.../thumb",
                "analysis_status": "analyzing",
                "estimated_time": "2-5 seconds"
            }
        }


class FoodImageAnalysisResponse(BaseModel):
    """Response with complete food image analysis."""
    image_id: str = Field(..., description="Image identifier")
    detected_food: Optional[Dict[str, Any]] = Field(None, description="Detected food information")
    nutrition: Optional[Dict[str, Any]] = Field(None, description="Nutritional information")
    can_correct: bool = Field(True, description="Whether user can submit corrections")
    analyzed_at: Optional[datetime] = Field(None, description="Analysis completion time")
    status: ImageStatus = Field(..., description="Current status")
    error_message: Optional[str] = Field(None, description="Error message if failed")
    
    class Config:
        json_schema_extra = {
            "example": {
                "image_id": "img_123abc",
                "detected_food": {
                    "name": "Grilled Chicken Breast",
                    "confidence": 0.92,
                    "alternatives": ["Chicken", "Poultry", "Meat"]
                },
                "nutrition": {
                    "serving_size": "100g",
                    "calories": 165,
                    "protein": 31,
                    "carbs": 0,
                    "fats": 3.6
                },
                "can_correct": True,
                "analyzed_at": "2025-11-20T10:30:00Z",
                "status": "completed"
            }
        }


class FoodCorrectionRequest(BaseModel):
    """Request to correct food identification."""
    correct_food_name: str = Field(..., min_length=1, max_length=200, description="Correct food name")
    
    class Config:
        json_schema_extra = {
            "example": {
                "correct_food_name": "Burger"
            }
        }


class MLTrainingData(BaseModel):
    """Data collected for ML model improvement."""
    training_id: str = Field(..., description="Unique training data identifier")
    image_id: str = Field(..., description="Associated image ID")
    user_id: str = Field(..., description="User who provided correction")
    predicted_food: str = Field(..., description="ML predicted food name")
    actual_food: str = Field(..., description="User-confirmed actual food name")
    confidence_score: float = Field(..., ge=0.0, le=1.0, description="Original confidence score")
    created_at: datetime = Field(default_factory=datetime.utcnow, description="Creation timestamp")
    image_url: Optional[str] = Field(None, description="Image URL for training")
    
    class Config:
        json_schema_extra = {
            "example": {
                "training_id": "train_789ghi",
                "image_id": "img_123abc",
                "user_id": "user_456def",
                "predicted_food": "Sandwich",
                "actual_food": "Burger",
                "confidence_score": 0.78,
                "created_at": "2025-11-20T10:35:00Z"
            }
        }
