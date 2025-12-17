"""
Validation utilities for the BIM nutrition app backend.
"""
import re
from datetime import datetime, date
from typing import Any, Dict, List, Optional, Union
from email_validator import validate_email, EmailNotValidError

from .exceptions import ValidationError


class Validator:
    """Utility class for common validation operations."""
    
    @staticmethod
    def validate_email_address(email: str) -> str:
        """Validate and normalize email address."""
        try:
            validated = validate_email(email)
            return validated.email
        except EmailNotValidError as e:
            raise ValidationError(f"Invalid email address: {str(e)}")
    
    @staticmethod
    def validate_phone_number(phone: str) -> str:
        """Validate phone number format."""
        # Remove all non-digit characters
        digits = re.sub(r'[^\d+]', '', phone)
        
        # Basic validation - should start with + and have 10-15 digits
        if not re.match(r'^\+\d{10,15}$', digits):
            raise ValidationError(
                "Phone number must be in international format (+1234567890) "
                "with 10-15 digits"
            )
        
        return digits
    
    @staticmethod
    def validate_password_strength(password: str) -> bool:
        """Validate password strength."""
        if len(password) < 8:
            raise ValidationError("Password must be at least 8 characters long")
        
        if not re.search(r'[A-Z]', password):
            raise ValidationError("Password must contain at least one uppercase letter")
        
        if not re.search(r'[a-z]', password):
            raise ValidationError("Password must contain at least one lowercase letter")
        
        if not re.search(r'\d', password):
            raise ValidationError("Password must contain at least one number")
        
        if not re.search(r'[!@#$%^&*(),.?":{}|<>]', password):
            raise ValidationError("Password must contain at least one special character")
        
        return True
    
    @staticmethod
    def validate_age(birth_date: date, min_age: int = 13) -> int:
        """Validate age and return calculated age."""
        today = date.today()
        age = today.year - birth_date.year - ((today.month, today.day) < (birth_date.month, birth_date.day))
        
        if age < min_age:
            raise ValidationError(f"User must be at least {min_age} years old")
        
        if age > 120:
            raise ValidationError("Invalid birth date")
        
        return age
    
    @staticmethod
    def validate_weight(weight_kg: float, min_weight: float = 20.0, max_weight: float = 500.0) -> float:
        """Validate weight value."""
        if not isinstance(weight_kg, (int, float)):
            raise ValidationError("Weight must be a number")
        
        if weight_kg < min_weight:
            raise ValidationError(f"Weight must be at least {min_weight} kg")
        
        if weight_kg > max_weight:
            raise ValidationError(f"Weight cannot exceed {max_weight} kg")
        
        return float(weight_kg)
    
    @staticmethod
    def validate_height(height_cm: float, min_height: float = 50.0, max_height: float = 300.0) -> float:
        """Validate height value."""
        if not isinstance(height_cm, (int, float)):
            raise ValidationError("Height must be a number")
        
        if height_cm < min_height:
            raise ValidationError(f"Height must be at least {min_height} cm")
        
        if height_cm > max_height:
            raise ValidationError(f"Height cannot exceed {max_height} cm")
        
        return float(height_cm)
    
    @staticmethod
    def validate_nutrition_value(value: float, nutrient_name: str, min_value: float = 0.0) -> float:
        """Validate nutritional value."""
        if not isinstance(value, (int, float)):
            raise ValidationError(f"{nutrient_name} must be a number")
        
        if value < min_value:
            raise ValidationError(f"{nutrient_name} cannot be negative")
        
        # Set reasonable upper limits for common nutrients
        upper_limits = {
            'calories': 2000,  # per 100g
            'protein': 100,    # per 100g
            'carbohydrates': 100,  # per 100g
            'fat': 100,        # per 100g
            'fiber': 50,       # per 100g
            'sodium': 5000,    # mg per 100g
        }
        
        limit_key = nutrient_name.lower().split('_')[0]  # Extract base name (e.g., 'protein' from 'protein_g')
        if limit_key in upper_limits and value > upper_limits[limit_key]:
            raise ValidationError(f"{nutrient_name} value seems unusually high: {value}")
        
        return float(value)
    
    @staticmethod
    def validate_serving_amount(amount: float, unit: str) -> float:
        """Validate serving amount."""
        if not isinstance(amount, (int, float)):
            raise ValidationError("Serving amount must be a number")
        
        if amount <= 0:
            raise ValidationError("Serving amount must be positive")
        
        # Set reasonable upper limits based on unit
        unit_limits = {
            'g': 5000,      # 5kg max
            'oz': 176,      # ~5kg in oz
            'cup': 20,      # 20 cups max
            'tbsp': 100,    # 100 tablespoons max
            'tsp': 300,     # 300 teaspoons max
            'pieces': 100,  # 100 pieces max
            'slices': 50,   # 50 slices max
            'ml': 5000,     # 5L max
            'fl_oz': 169,   # ~5L in fl oz
        }
        
        if unit in unit_limits and amount > unit_limits[unit]:
            raise ValidationError(f"Serving amount seems unusually high: {amount} {unit}")
        
        return float(amount)
    
    @staticmethod
    def validate_date_range(start_date: date, end_date: date, max_days: int = 365) -> tuple:
        """Validate date range."""
        if start_date > end_date:
            raise ValidationError("Start date must be before end date")
        
        days_diff = (end_date - start_date).days
        if days_diff > max_days:
            raise ValidationError(f"Date range cannot exceed {max_days} days")
        
        return start_date, end_date
    
    @staticmethod
    def validate_timezone(timezone: str) -> str:
        """Validate timezone string."""
        import pytz
        
        try:
            pytz.timezone(timezone)
            return timezone
        except pytz.exceptions.UnknownTimeZoneError:
            raise ValidationError(f"Invalid timezone: {timezone}")
    
    @staticmethod
    def validate_country_code(country: str) -> str:
        """Validate country name or code."""
        # List of common countries (in production, use a proper country list)
        valid_countries = [
            'United States', 'Canada', 'United Kingdom', 'Australia', 'Germany',
            'France', 'Spain', 'Italy', 'Japan', 'South Korea', 'China', 'India',
            'Brazil', 'Mexico', 'Argentina', 'Netherlands', 'Sweden', 'Norway',
            'Denmark', 'Finland', 'Switzerland', 'Austria', 'Belgium', 'Portugal',
            'Greece', 'Turkey', 'Russia', 'South Africa', 'Egypt', 'Nigeria'
        ]
        
        if country not in valid_countries:
            # In production, you might want to just log this and allow it
            pass  # For now, allow any country
        
        return country
    
    @staticmethod
    def sanitize_string(text: str, max_length: int = None, allow_html: bool = False) -> str:
        """Sanitize text input."""
        if not isinstance(text, str):
            raise ValidationError("Input must be a string")
        
        # Remove leading/trailing whitespace
        text = text.strip()
        
        # Check length
        if max_length and len(text) > max_length:
            raise ValidationError(f"Text cannot exceed {max_length} characters")
        
        # Remove HTML tags if not allowed
        if not allow_html:
            text = re.sub(r'<[^>]+>', '', text)
        
        # Remove null bytes and other problematic characters
        text = text.replace('\x00', '')
        
        return text
    
    @staticmethod
    def validate_file_type(filename: str, allowed_types: List[str]) -> str:
        """Validate file type by extension."""
        if not filename:
            raise ValidationError("Filename is required")
        
        # Extract extension
        extension = filename.lower().split('.')[-1] if '.' in filename else ''
        
        if not extension:
            raise ValidationError("File must have an extension")
        
        if extension not in allowed_types:
            raise ValidationError(f"File type .{extension} not allowed. Allowed types: {', '.join(allowed_types)}")
        
        return filename
    
    @staticmethod
    def validate_file_size(file_size: int, max_size_mb: int = 10) -> int:
        """Validate file size."""
        max_size_bytes = max_size_mb * 1024 * 1024
        
        if file_size > max_size_bytes:
            raise ValidationError(f"File size cannot exceed {max_size_mb} MB")
        
        if file_size <= 0:
            raise ValidationError("File cannot be empty")
        
        return file_size


def validate_model_data(data: Dict[str, Any], required_fields: List[str]) -> Dict[str, Any]:
    """Validate that required fields are present in data."""
    missing_fields = [field for field in required_fields if field not in data or data[field] is None]
    
    if missing_fields:
        raise ValidationError(f"Missing required fields: {', '.join(missing_fields)}")
    
    return data


def validate_pagination_params(limit: int, offset: int, max_limit: int = 100) -> tuple:
    """Validate pagination parameters."""
    if limit < 1:
        raise ValidationError("Limit must be at least 1")
    
    if limit > max_limit:
        raise ValidationError(f"Limit cannot exceed {max_limit}")
    
    if offset < 0:
        raise ValidationError("Offset cannot be negative")
    
    return limit, offset