"""
Additional models for image handling and weather caching.
"""
from datetime import datetime, date
from typing import Optional, List, Dict, Any
from pydantic import BaseModel, Field
from enum import Enum


class ImageType(str, Enum):
    """Types of images in the system."""
    FOOD_PHOTO = "food_photo"
    MEAL_PHOTO = "meal_photo"
    PROGRESS_PHOTO = "progress_photo"
    PROFILE_PHOTO = "profile_photo"
    RECIPE_PHOTO = "recipe_photo"


class ImageStatus(str, Enum):
    """Image processing status."""
    UPLOADED = "uploaded"
    PROCESSING = "processing"
    PROCESSED = "processed"
    FAILED = "failed"
    DELETED = "deleted"


class FoodImageModel(BaseModel):
    """Food and meal image metadata."""
    
    image_id: str = Field(..., description="Unique image identifier")
    user_id: str = Field(..., description="User who uploaded the image")
    
    # Image classification
    image_type: ImageType = Field(..., description="Type of image")
    
    # Storage information
    storage_path: str = Field(..., description="Path in Firebase Storage")
    original_filename: str = Field(..., description="Original filename")
    file_size_bytes: int = Field(..., ge=0, description="File size in bytes")
    content_type: str = Field(..., description="MIME type")
    
    # Image properties
    width: Optional[int] = Field(None, description="Image width in pixels")
    height: Optional[int] = Field(None, description="Image height in pixels")
    
    # Processing status
    status: ImageStatus = Field(default=ImageStatus.UPLOADED, description="Processing status")
    thumbnail_path: Optional[str] = Field(None, description="Thumbnail image path")
    compressed_path: Optional[str] = Field(None, description="Compressed image path")
    
    # AI analysis results (if applicable)
    detected_foods: Optional[List[str]] = Field(None, description="AI-detected food items")
    confidence_scores: Optional[Dict[str, float]] = Field(None, description="Detection confidence scores")
    nutrition_analysis: Optional[Dict[str, Any]] = Field(None, description="AI-generated nutrition estimates")
    
    # Associations
    meal_id: Optional[str] = Field(None, description="Associated meal ID")
    recipe_id: Optional[str] = Field(None, description="Associated recipe ID")
    daily_log_id: Optional[str] = Field(None, description="Associated daily log ID")
    
    # Metadata
    description: Optional[str] = Field(None, max_length=200, description="User description")
    tags: List[str] = Field(default_factory=list, description="Image tags")
    location: Optional[str] = Field(None, description="Where photo was taken")
    
    # Privacy settings
    is_public: bool = Field(default=False, description="Whether image is publicly viewable")
    
    # Timestamps
    uploaded_at: datetime = Field(default_factory=datetime.utcnow, description="Upload timestamp")
    processed_at: Optional[datetime] = Field(None, description="Processing completion timestamp")


class ImageUploadModel(BaseModel):
    """Model for image upload requests."""
    
    user_id: str
    image_type: ImageType
    original_filename: str
    content_type: str
    description: Optional[str] = None
    meal_id: Optional[str] = None
    recipe_id: Optional[str] = None
    daily_log_id: Optional[str] = None
    tags: Optional[List[str]] = None


class WeatherCondition(str, Enum):
    """Weather condition types."""
    CLEAR = "clear"
    PARTLY_CLOUDY = "partly_cloudy"
    CLOUDY = "cloudy"
    OVERCAST = "overcast"
    LIGHT_RAIN = "light_rain"
    RAIN = "rain"
    HEAVY_RAIN = "heavy_rain"
    THUNDERSTORM = "thunderstorm"
    SNOW = "snow"
    FOG = "fog"
    WINDY = "windy"


class WeatherCacheModel(BaseModel):
    """Cached weather data with TTL."""
    
    cache_id: str = Field(..., description="Unique cache identifier")
    
    # Location information
    location_key: str = Field(..., description="Location identifier (lat_lon or city)")
    latitude: float = Field(..., ge=-90, le=90, description="Latitude")
    longitude: float = Field(..., ge=-180, le=180, description="Longitude")
    city: Optional[str] = Field(None, description="City name")
    country: Optional[str] = Field(None, description="Country name")
    
    # Weather data
    date: date = Field(..., description="Weather date")
    temperature_c: float = Field(..., description="Temperature in Celsius")
    temperature_f: float = Field(..., description="Temperature in Fahrenheit")
    feels_like_c: Optional[float] = Field(None, description="Feels like temperature in Celsius")
    feels_like_f: Optional[float] = Field(None, description="Feels like temperature in Fahrenheit")
    
    # Weather conditions
    condition: WeatherCondition = Field(..., description="Weather condition")
    condition_description: str = Field(..., description="Detailed weather description")
    humidity_percent: Optional[int] = Field(None, ge=0, le=100, description="Humidity percentage")
    wind_speed_kmh: Optional[float] = Field(None, ge=0, description="Wind speed in km/h")
    wind_speed_mph: Optional[float] = Field(None, ge=0, description="Wind speed in mph")
    wind_direction: Optional[str] = Field(None, description="Wind direction")
    
    # Additional weather data
    uv_index: Optional[int] = Field(None, ge=0, le=15, description="UV index")
    visibility_km: Optional[float] = Field(None, ge=0, description="Visibility in km")
    pressure_mb: Optional[float] = Field(None, ge=0, description="Atmospheric pressure in mb")
    
    # Data source and freshness
    data_source: str = Field(..., description="Weather data provider")
    api_response: Optional[Dict[str, Any]] = Field(None, description="Raw API response for debugging")
    
    # TTL management
    cached_at: datetime = Field(default_factory=datetime.utcnow, description="When data was cached")
    expires_at: datetime = Field(..., description="When cache expires")
    is_expired: bool = Field(default=False, description="Whether cache is expired")
    
    # Usage tracking
    access_count: int = Field(default=0, ge=0, description="Number of times accessed")
    last_accessed: Optional[datetime] = Field(None, description="Last access timestamp")


class WeatherRequestModel(BaseModel):
    """Model for weather data requests."""
    
    latitude: float = Field(..., ge=-90, le=90, description="Latitude")
    longitude: float = Field(..., ge=-180, le=180, description="Longitude")
    date: Optional[date] = Field(None, description="Specific date (defaults to today)")
    include_forecast: bool = Field(default=False, description="Include forecast data")
    force_refresh: bool = Field(default=False, description="Force cache refresh")


# Model exports initialization
__all__ = [
    "ImageType",
    "ImageStatus", 
    "FoodImageModel",
    "ImageUploadModel",
    "WeatherCondition",
    "WeatherCacheModel",
    "WeatherRequestModel"
]