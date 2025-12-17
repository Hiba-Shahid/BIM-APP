"""
Configuration settings for the BIM nutrition tracking backend.
Handles environment variables and application settings.
"""
import os
from typing import Optional
from pydantic_settings import BaseSettings
from dotenv import load_dotenv

load_dotenv()


class Settings(BaseSettings):
    """Application settings with environment variable support."""
    
    # Firebase Configuration
    firebase_credentials: Optional[str] = None
    firebase_key_path: Optional[str] = "config/firebase-key.json"
    firebase_storage_bucket: str = "bim-nutrition-app.appspot.com"
    firebase_project_id: str = "bim-nutrition-app"
    
    # Application Configuration
    app_name: str = "BIM Nutrition Backend"
    app_version: str = "1.0.0"
    debug: bool = False
    environment: str = "development"
    
    # API Configuration
    api_host: str = "0.0.0.0"
    api_port: int = 8000
    cors_origins: list[str] = ["http://localhost:3000", "https://localhost:3000"]
    
    # Logging Configuration
    log_level: str = "INFO"
    log_format: str = "json"
    
    # Cache Configuration
    weather_cache_ttl_hours: int = 2
    food_cache_ttl_hours: int = 24
    
    # File Upload Configuration
    max_image_size_mb: int = 10
    allowed_image_types: list[str] = ["image/jpeg", "image/png", "image/webp"]
    
    # Data Processing Configuration
    batch_size: int = 100
    max_concurrent_operations: int = 10
    
    # External API Keys
    openweather_api_key: Optional[str] = None
    openweather_base_url: str = "https://api.openweathermap.org/data/2.5/weather"
    
    # Weather Service Configuration
    weather_cache_duration: int = 3600  # 1 hour in seconds
    weather_cache_stale_duration: int = 86400  # 24 hours in seconds
    weather_rate_limit_per_minute: int = 50
    
    # JWT Authentication Configuration
    jwt_secret_key: str = "your-super-secret-jwt-key-change-in-production"
    jwt_refresh_secret_key: Optional[str] = None
    access_token_expire_minutes: int = 30
    refresh_token_expire_days: int = 7
    
    # Email Configuration
    email_provider: str = "smtp"
    email_from_address: str = "noreply@bim-nutrition.com"
    email_from_name: str = "BIM Nutrition"
    frontend_url: str = "http://localhost:3000"
    smtp_host: str = "smtp.gmail.com"
    smtp_port: int = 587
    smtp_username: Optional[str] = None
    smtp_password: Optional[str] = None
    sendgrid_api_key: Optional[str] = None
    
    class Config:
        env_file = ".env"
        env_file_encoding = "utf-8"
        case_sensitive = False
        extra = "ignore"  # Ignore extra fields not defined in the model


# Global settings instance
settings = Settings()


def get_settings() -> Settings:
    """Get application settings instance."""
    return settings