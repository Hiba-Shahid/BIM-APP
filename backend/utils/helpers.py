"""
Utility functions for the BIM nutrition app backend.
"""
import hashlib
import secrets
import uuid
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional, Union
from decimal import Decimal, ROUND_HALF_UP

from .exceptions import ValidationError


def generate_unique_id(prefix: str = "") -> str:
    """Generate a unique identifier."""
    unique_id = str(uuid.uuid4())
    return f"{prefix}_{unique_id}" if prefix else unique_id


def generate_secure_token(length: int = 32) -> str:
    """Generate a secure random token."""
    return secrets.token_urlsafe(length)


def generate_hash(data: str, salt: str = None) -> tuple:
    """Generate a hash with salt."""
    if salt is None:
        salt = secrets.token_hex(16)
    
    hash_obj = hashlib.pbkdf2_hmac('sha256', data.encode(), salt.encode(), 100000)
    return hash_obj.hex(), salt


def verify_hash(data: str, hash_value: str, salt: str) -> bool:
    """Verify a hash with salt."""
    computed_hash, _ = generate_hash(data, salt)
    return secrets.compare_digest(hash_value, computed_hash)


def get_utc_now() -> datetime:
    """Get current UTC datetime."""
    return datetime.now(timezone.utc)


def format_datetime(dt: datetime, format_str: str = "%Y-%m-%d %H:%M:%S") -> str:
    """Format datetime to string."""
    return dt.strftime(format_str)


def parse_datetime(date_str: str, format_str: str = "%Y-%m-%d %H:%M:%S") -> datetime:
    """Parse string to datetime."""
    try:
        return datetime.strptime(date_str, format_str)
    except ValueError as e:
        raise ValidationError(f"Invalid date format: {str(e)}")


def round_decimal(value: Union[float, Decimal], decimal_places: int = 2) -> float:
    """Round a decimal value to specified places."""
    if isinstance(value, float):
        value = Decimal(str(value))
    
    rounded = value.quantize(Decimal('0.1') ** decimal_places, rounding=ROUND_HALF_UP)
    return float(rounded)


def calculate_bmi(weight_kg: float, height_cm: float) -> float:
    """Calculate Body Mass Index."""
    height_m = height_cm / 100
    bmi = weight_kg / (height_m ** 2)
    return round_decimal(bmi, 1)


def get_bmi_category(bmi: float) -> str:
    """Get BMI category based on WHO standards."""
    if bmi < 18.5:
        return "underweight"
    elif bmi < 25:
        return "normal_weight"
    elif bmi < 30:
        return "overweight"
    else:
        return "obese"


def calculate_bmi(weight_kg: float, height_cm: float) -> float:
    """
    Calculate Body Mass Index (BMI).
    
    Args:
        weight_kg: Weight in kilograms
        height_cm: Height in centimeters
        
    Returns:
        BMI value
    """
    height_m = height_cm / 100.0
    return weight_kg / (height_m ** 2)


def get_bmi_category(bmi: float) -> str:
    """
    Get BMI category based on WHO standards.
    
    Args:
        bmi: BMI value
        
    Returns:
        BMI category string
    """
    if bmi < 18.5:
        return "Underweight"
    elif bmi < 25.0:
        return "Normal"
    elif bmi < 30.0:
        return "Overweight"
    else:
        return "Obese"


def calculate_bmr(weight_kg: float, height_cm: float, age: int, gender: str) -> float:
    """Calculate Basal Metabolic Rate using Mifflin-St Jeor equation."""
    if gender.lower() in ['male', 'm']:
        bmr = 10 * weight_kg + 6.25 * height_cm - 5 * age + 5
    else:
        bmr = 10 * weight_kg + 6.25 * height_cm - 5 * age - 161
    
    return round_decimal(bmr)


def calculate_tdee(bmr: float, activity_level: str) -> float:
    """Calculate Total Daily Energy Expenditure."""
    activity_multipliers = {
        'sedentary': 1.2,
        'lightly_active': 1.375,
        'moderately_active': 1.55,
        'very_active': 1.725,
        'extremely_active': 1.9
    }
    
    multiplier = activity_multipliers.get(activity_level.lower(), 1.2)
    tdee = bmr * multiplier
    
    return round_decimal(tdee)


def calculate_calorie_target(
    weight_kg: float, 
    height_cm: float, 
    age: int, 
    gender: str,
    activity_level: str,
    goal: str,
    target_weight_loss_per_week: float = 0.5
) -> float:
    """Calculate daily calorie target based on goals."""
    bmr = calculate_bmr(weight_kg, height_cm, age, gender)
    tdee = calculate_tdee(bmr, activity_level)
    
    # Adjust based on goal
    if goal.lower() == 'lose_weight':
        # 1 kg fat ≈ 7700 calories, so for 0.5kg/week = 3850 calories/week = 550 calories/day deficit
        calorie_deficit = target_weight_loss_per_week * 7700 / 7
        target_calories = tdee - calorie_deficit
    elif goal.lower() == 'gain_weight':
        # Similar calculation but surplus
        calorie_surplus = target_weight_loss_per_week * 7700 / 7
        target_calories = tdee + calorie_surplus
    else:  # maintain_weight
        target_calories = tdee
    
    # Ensure minimum safe calories
    min_calories = 1200 if gender.lower() in ['female', 'f'] else 1500
    target_calories = max(target_calories, min_calories)
    
    return round_decimal(target_calories)


def calculate_macros(
    calories: float, 
    protein_pct: float = 30, 
    carb_pct: float = 40, 
    fat_pct: float = 30
) -> Dict[str, float]:
    """Calculate macro targets from calories and percentages."""
    if abs((protein_pct + carb_pct + fat_pct) - 100) > 0.1:
        raise ValidationError("Macro percentages must sum to 100")
    
    protein_calories = calories * (protein_pct / 100)
    carb_calories = calories * (carb_pct / 100)
    fat_calories = calories * (fat_pct / 100)
    
    # Convert to grams (protein: 4 cal/g, carbs: 4 cal/g, fat: 9 cal/g)
    protein_g = round_decimal(protein_calories / 4)
    carb_g = round_decimal(carb_calories / 4)
    fat_g = round_decimal(fat_calories / 9)
    
    return {
        'protein_g': protein_g,
        'carbohydrates_g': carb_g,
        'fat_g': fat_g,
        'protein_pct': protein_pct,
        'carb_pct': carb_pct,
        'fat_pct': fat_pct
    }


def calculate_water_target(weight_kg: float, activity_level: str = 'moderate') -> float:
    """Calculate daily water intake target in milliliters."""
    # Base recommendation: 35ml per kg body weight
    base_water = weight_kg * 35
    
    # Adjust for activity
    activity_multipliers = {
        'sedentary': 1.0,
        'light': 1.1,
        'moderate': 1.2,
        'high': 1.3,
        'extreme': 1.4
    }
    
    multiplier = activity_multipliers.get(activity_level.lower(), 1.2)
    target_water = base_water * multiplier
    
    return round_decimal(target_water)


def convert_units(value: float, from_unit: str, to_unit: str) -> float:
    """Convert between different units."""
    # Weight conversions
    weight_conversions = {
        'kg': {'lb': 2.20462, 'g': 1000, 'oz': 35.274},
        'lb': {'kg': 0.453592, 'g': 453.592, 'oz': 16},
        'g': {'kg': 0.001, 'lb': 0.00220462, 'oz': 0.035274},
        'oz': {'kg': 0.0283495, 'lb': 0.0625, 'g': 28.3495}
    }
    
    # Height conversions
    height_conversions = {
        'cm': {'in': 0.393701, 'ft': 0.0328084, 'm': 0.01},
        'in': {'cm': 2.54, 'ft': 0.0833333, 'm': 0.0254},
        'ft': {'cm': 30.48, 'in': 12, 'm': 0.3048},
        'm': {'cm': 100, 'in': 39.3701, 'ft': 3.28084}
    }
    
    # Volume conversions
    volume_conversions = {
        'ml': {'l': 0.001, 'cup': 0.00422675, 'fl_oz': 0.033814, 'tbsp': 0.067628, 'tsp': 0.202884},
        'l': {'ml': 1000, 'cup': 4.22675, 'fl_oz': 33.814, 'tbsp': 67.628, 'tsp': 202.884},
        'cup': {'ml': 236.588, 'l': 0.236588, 'fl_oz': 8, 'tbsp': 16, 'tsp': 48},
        'fl_oz': {'ml': 29.5735, 'l': 0.0295735, 'cup': 0.125, 'tbsp': 2, 'tsp': 6},
        'tbsp': {'ml': 14.7868, 'l': 0.0147868, 'cup': 0.0625, 'fl_oz': 0.5, 'tsp': 3},
        'tsp': {'ml': 4.92892, 'l': 0.00492892, 'cup': 0.0208333, 'fl_oz': 0.166667, 'tbsp': 0.333333}
    }
    
    # Find appropriate conversion table
    conversion_table = None
    for table in [weight_conversions, height_conversions, volume_conversions]:
        if from_unit in table and to_unit in table[from_unit]:
            conversion_table = table
            break
    
    if not conversion_table:
        raise ValidationError(f"Cannot convert from {from_unit} to {to_unit}")
    
    conversion_factor = conversion_table[from_unit][to_unit]
    converted_value = value * conversion_factor
    
    return round_decimal(converted_value, 3)


def paginate_list(items: List[Any], page: int, per_page: int) -> Dict[str, Any]:
    """Paginate a list of items."""
    if page < 1:
        page = 1
    
    if per_page < 1:
        per_page = 10
    
    start_index = (page - 1) * per_page
    end_index = start_index + per_page
    
    paginated_items = items[start_index:end_index]
    
    total_items = len(items)
    total_pages = (total_items + per_page - 1) // per_page
    
    return {
        'items': paginated_items,
        'page': page,
        'per_page': per_page,
        'total_items': total_items,
        'total_pages': total_pages,
        'has_next': page < total_pages,
        'has_prev': page > 1
    }


def sanitize_filename(filename: str) -> str:
    """Sanitize filename for safe storage."""
    import re
    
    # Remove path separators and other problematic characters
    safe_name = re.sub(r'[<>:"/\\|?*]', '', filename)
    
    # Replace spaces with underscores
    safe_name = re.sub(r'\s+', '_', safe_name)
    
    # Limit length
    if len(safe_name) > 100:
        name_part, ext = safe_name.rsplit('.', 1) if '.' in safe_name else (safe_name, '')
        safe_name = name_part[:95] + ('.' + ext if ext else '')
    
    return safe_name


def generate_slug(text: str, max_length: int = 50) -> str:
    """Generate URL-friendly slug from text."""
    import re
    
    # Convert to lowercase and replace spaces with hyphens
    slug = text.lower().strip()
    slug = re.sub(r'[^\w\s-]', '', slug)
    slug = re.sub(r'[-\s]+', '-', slug)
    
    # Remove leading/trailing hyphens
    slug = slug.strip('-')
    
    # Truncate if too long
    if len(slug) > max_length:
        slug = slug[:max_length].rstrip('-')
    
    return slug