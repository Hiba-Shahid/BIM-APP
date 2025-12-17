"""
Service layer initialization.
Provides access to all service classes.
"""
from .base_service import BaseService
from .user_service import UserService
from .food_service import FoodService, food_service
from .weather_service import WeatherService
from .admin_service import AdminService, admin_service

# Initialize service instances
user_service = UserService()
# food_service already initialized in food_service.py
weather_service = WeatherService()
# admin_service already initialized in admin_service.py

__all__ = [
    'BaseService',
    'UserService',
    'FoodService',
    'WeatherService',
    'AdminService',
    'user_service',
    'food_service',
    'weather_service',
    'admin_service'
]