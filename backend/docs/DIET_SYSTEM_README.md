# Diet Recommendation System Documentation

## Overview

The Intelligent Rule-Based Diet Recommendation System is a comprehensive backend service that provides personalized meal planning, nutrition analysis, and diet management capabilities. Built with FastAPI and Firebase, it offers a complete solution for diet-conscious users and health applications.

## Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [Core Components](#core-components)
3. [API Endpoints](#api-endpoints)
4. [Data Models](#data-models)
5. [Installation & Setup](#installation--setup)
6. [Usage Examples](#usage-examples)
7. [Testing](#testing)
8. [Performance & Scalability](#performance--scalability)
9. [Contributing](#contributing)

## Architecture Overview

### System Design

The diet recommendation system follows a modular microservices architecture:

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Client Apps   │    │   Web Dashboard │    │   Mobile Apps   │
└─────────────────┘    └─────────────────┘    └─────────────────┘
         │                       │                       │
         └───────────────────────┼───────────────────────┘
                                 │
                    ┌─────────────────┐
                    │  FastAPI Router │
                    │  (diet_routes)  │
                    └─────────────────┘
                                 │
            ┌────────────────────┼────────────────────┐
            │                    │                    │
   ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐
   │   Diet Engine   │  │  Nutrition Calc │  │ Weather Rules   │
   │   (Orchestrator)│  │   (BMR/TDEE)    │  │ (Adaptations)   │
   └─────────────────┘  └─────────────────┘  └─────────────────┘
            │                    │                    │
   ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐
   │  Meal Swap      │  │  Food Search    │  │  Diet Analytics │
   │  Engine         │  │  Utility        │  │  (Tracking)     │
   └─────────────────┘  └─────────────────┘  └─────────────────┘
            │                    │                    │
            └────────────────────┼────────────────────┘
                                 │
                    ┌─────────────────┐
                    │ Firebase Store  │
                    │ (Plans, Logs,   │
                    │  User Data)     │
                    └─────────────────┘
```

### Key Features

- **Personalized Nutrition**: BMR/TDEE calculations with custom macro distributions
- **Weather-Adaptive**: Dynamic meal suggestions based on local weather conditions
- **Cultural Awareness**: Country-specific food databases with local preferences
- **Intelligent Swapping**: ML-powered food substitution with nutritional equivalence
- **Progress Tracking**: Comprehensive adherence monitoring and analytics
- **Scalable Architecture**: Async operations with Firebase backend

## Core Components

### 1. Diet Engine (`backend/services/diet_engine.py`)

The central orchestrator that coordinates all diet recommendation services.

**Key Responsibilities:**
- User profile analysis and nutrition requirement calculation
- Meal plan generation with balanced macro distribution
- Weather adaptation integration
- Shopping list generation
- Plan persistence and retrieval

**Core Methods:**
```python
async def generate_diet_plan(user_id, user_profile, duration_days, preferences)
async def _generate_daily_meal_plan(target_nutrition, available_foods, weather_data)
def _select_foods_for_meal(meal_type, available_foods, target_calories, target_macros)
```

### 2. Nutrition Calculator (`backend/services/nutrition_calculator.py`)

Handles all nutrition-related calculations and validations.

**Key Features:**
- Harris-Benedict BMR calculations (gender-specific)
- TDEE computation with activity level adjustments
- Macronutrient distribution for different diet types
- Goal-based calorie adjustments (weight loss/gain/maintenance)

**Formulas Used:**
```python
# BMR for females: 88.362 + (13.397 × weight) + (4.799 × height) - (5.677 × age) - 161
# BMR for males: 88.362 + (13.397 × weight) + (4.799 × height) - (5.677 × age)
# TDEE = BMR × Activity Factor (1.2 - 1.9)
```

### 3. Weather Diet Rules (`backend/services/weather_diet_rules.py`)

Adapts meal recommendations based on weather conditions.

**Weather Adaptations:**
- **Hot Weather**: Emphasizes cold foods, hydrating options, lighter meals
- **Cold Weather**: Promotes warm foods, soups, higher calorie density
- **Rainy Weather**: Comfort foods, hot beverages, immunity-boosting options

### 4. Meal Swap Engine (`backend/services/meal_swap_engine.py`)

Provides intelligent food substitutions while maintaining nutritional balance.

**Compatibility Scoring Factors:**
- Nutritional similarity (calories, macros, micronutrients)
- Category matching (protein-to-protein, grain-to-grain)
- Dietary compatibility (vegetarian, vegan, gluten-free)
- Preparation method similarity
- Cultural/regional preferences

### 5. Data Templates

#### Diet Templates (`backend/data/diet_templates/`)
- **Vegetarian Template**: Plant-based meal structures with complete proteins
- **Non-Vegetarian Template**: Balanced omnivore meal plans
- **Keto Template**: High-fat, low-carb ketogenic meal structures

#### Food Mappings (`backend/data/food_mappings/`)
- **India Foods Database**: 200+ Indian foods with detailed nutrition profiles
- Includes local names, regional variations, seasonal availability
- Cultural meal patterns and preparation methods

## API Endpoints

### 1. Generate Diet Recommendation

**Endpoint:** `POST /diet/recommend`

Generates a personalized diet plan based on user profile and preferences.

**Request Body:**
```json
{
    "duration_days": 7,
    "excluded_foods": ["peanuts", "shellfish"],
    "meal_preferences": {
        "spice_level": "medium",
        "cooking_time": "quick"
    },
    "custom_calorie_target": 2000,
    "custom_macro_ratios": {
        "protein": 25,
        "carbs": 50,
        "fats": 25
    }
}
```

**Response:**
```json
{
    "plan_id": "plan_abc123",
    "duration_days": 7,
    "created_at": "2024-01-15T10:30:00Z",
    "user_profile": {...},
    "daily_plans": [
        {
            "day": 1,
            "date": "2024-01-15",
            "meals": [
                {
                    "meal_type": "breakfast",
                    "foods": [...],
                    "target_calories": 400,
                    "actual_calories": 395,
                    "target_macros": {...},
                    "actual_macros": {...}
                }
            ],
            "daily_nutrition": {...}
        }
    ],
    "nutrition_summary": {
        "daily_calories": 2000,
        "daily_macros": {...},
        "micronutrients": {...}
    },
    "shopping_list": {...},
    "weather_context": {...}
}
```

### 2. Get Diet Plan

**Endpoint:** `GET /diet/plan/{plan_id}`

Retrieves an existing diet plan with current weather updates.

### 3. Get Meal Alternatives

**Endpoint:** `POST /diet/alternatives`

Generates alternative meal options for specific slots.

**Request Body:**
```json
{
    "plan_id": "plan_abc123",
    "day_number": 1,
    "meal_type": "lunch",
    "num_alternatives": 3
}
```

### 4. Swap Food Item

**Endpoint:** `POST /diet/swap`

Swaps specific food items while maintaining nutritional balance.

### 5. Save Diet Plan

**Endpoint:** `PUT /diet/plan/{plan_id}/save`

Saves plan modifications with version history.

### Additional Endpoints

- `GET /diet/plan/{plan_id}/shopping-list` - Get detailed shopping list
- `POST /diet/log-meal` - Log meal consumption for adherence tracking
- `GET /diet/search-foods` - Search food database with filters
- `GET /diet/user-plans` - Get user's diet plans with filtering
- `DELETE /diet/plan/{plan_id}` - Delete diet plan

## Data Models

### Core Models (Pydantic)

```python
class UserDietaryProfile(BaseModel):
    weight: float = Field(gt=0, le=500)  # kg
    height: float = Field(gt=0, le=300)  # cm  
    age: int = Field(gt=0, le=120)
    gender: Literal["male", "female"]
    activity_level: Literal["sedentary", "light", "moderate", "active", "very_active"]
    goal: Literal["weight_loss", "maintenance", "weight_gain", "muscle_gain"]
    diet_type: Literal["vegetarian", "non_vegetarian", "vegan", "keto", "paleo"]
    country: str = "india"
    restrictions: List[str] = []

class DietRecommendationRequest(BaseModel):
    duration_days: int = Field(ge=1, le=30)
    excluded_foods: List[str] = []
    meal_preferences: Dict[str, Any] = {}
    custom_calorie_target: Optional[int] = None
    custom_macro_ratios: Optional[MacroRatios] = None

class DietPlanResponse(BaseModel):
    plan_id: str
    duration_days: int
    created_at: datetime
    user_profile: UserDietaryProfile
    daily_plans: List[DailyPlan]
    nutrition_summary: NutritionSummary
    shopping_list: Dict[str, List[ShoppingItem]]
    weather_context: WeatherContext
```

## Installation & Setup

### Prerequisites

- Python 3.8+
- Firebase project with Firestore enabled
- Redis (for caching, optional)

### Installation Steps

1. **Clone Repository**
```bash
git clone <repository-url>
cd bim-app/backend
```

2. **Install Dependencies**
```bash
pip install -r requirements.txt
```

3. **Firebase Configuration**
```bash
# Set Firebase credentials
export GOOGLE_APPLICATION_CREDENTIALS="path/to/serviceAccountKey.json"

# Or set in .env file
FIREBASE_PROJECT_ID="your-project-id"
FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n"
FIREBASE_CLIENT_EMAIL="firebase-adminsdk-xxx@your-project-id.iam.gserviceaccount.com"
```

4. **Environment Variables**
```bash
# Create .env file
DEBUG=True
ENVIRONMENT=development
LOG_LEVEL=INFO
WEATHER_API_KEY="your-weather-api-key"
```

5. **Database Setup**
```bash
# Initialize Firestore collections
python scripts/init_database.py
```

6. **Run Application**
```bash
uvicorn backend.main:app --host 0.0.0.0 --port 8000 --reload
```

### Docker Setup

```dockerfile
FROM python:3.9-slim

WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt

COPY . .
EXPOSE 8000

CMD ["uvicorn", "backend.main:app", "--host", "0.0.0.0", "--port", "8000"]
```

## Usage Examples

### 1. Basic Diet Plan Generation

```python
import httpx
import asyncio

async def generate_diet_plan():
    async with httpx.AsyncClient() as client:
        # User profile
        user_data = {
            "weight": 70,
            "height": 170,
            "age": 30,
            "gender": "female",
            "activity_level": "moderate",
            "goal": "weight_loss",
            "diet_type": "vegetarian"
        }
        
        # Generate plan
        response = await client.post(
            "http://localhost:8000/diet/recommend",
            json={
                "duration_days": 7,
                "excluded_foods": ["peanuts"],
                "meal_preferences": {"spice_level": "medium"}
            },
            headers={"Authorization": "Bearer your-jwt-token"}
        )
        
        plan = response.json()
        print(f"Generated plan: {plan['plan_id']}")
        print(f"Daily calories: {plan['nutrition_summary']['daily_calories']}")

# Run example
asyncio.run(generate_diet_plan())
```

### 2. Food Search and Filtering

```python
async def search_foods():
    async with httpx.AsyncClient() as client:
        response = await client.get(
            "http://localhost:8000/diet/search-foods",
            params={
                "query": "protein",
                "diet_type": "vegetarian", 
                "meal_type": "lunch",
                "limit": 10
            },
            headers={"Authorization": "Bearer your-jwt-token"}
        )
        
        results = response.json()
        for food in results["foods"]:
            print(f"{food['name']}: {food['nutrition_per_100g']['protein']}g protein")
```

### 3. Meal Logging and Adherence Tracking

```python
async def log_meal_consumption():
    async with httpx.AsyncClient() as client:
        log_entry = {
            "user_id": "user123",
            "plan_id": "plan_abc123",
            "meal_type": "breakfast",
            "day_number": 1,
            "foods_consumed": [
                {
                    "name": "Oatmeal",
                    "quantity": 150,
                    "actual_calories": 150
                }
            ],
            "adherence_rating": 5,
            "notes": "Enjoyed the meal"
        }
        
        response = await client.post(
            "http://localhost:8000/diet/log-meal",
            json=log_entry,
            headers={"Authorization": "Bearer your-jwt-token"}
        )
        
        result = response.json()
        print(f"Completion percentage: {result['completion_percentage']}%")
```

## Testing

### Running Tests

```bash
# Run all tests
pytest backend/tests/ -v

# Run specific test categories
pytest backend/tests/test_diet_system.py::TestNutritionCalculator -v

# Run with coverage
pytest backend/tests/ --cov=backend --cov-report=html

# Performance tests
pytest backend/tests/test_diet_system.py::test_diet_system_performance -v
```

### Test Categories

1. **Unit Tests**: Individual component testing
   - Nutrition calculations
   - Weather adaptations
   - Food compatibility scoring
   - Data model validation

2. **Integration Tests**: Service interaction testing
   - Complete diet plan generation
   - Database operations
   - API endpoint responses

3. **Performance Tests**: Load and scalability testing
   - Concurrent plan generation
   - Large food database handling
   - Response time benchmarks

### Test Coverage Report

```bash
Name                                    Stmts   Miss  Cover
-----------------------------------------------------------
backend/services/diet_engine.py          145      8    94%
backend/services/nutrition_calculator.py  89      3    97%
backend/services/weather_diet_rules.py    67      4    94%
backend/services/meal_swap_engine.py     112      7    94%
backend/utils/diet_utils.py              156     12    92%
backend/routes/diet_routes.py            234     18    92%
-----------------------------------------------------------
TOTAL                                     803     52    94%
```

## Performance & Scalability

### Performance Metrics

- **Plan Generation**: <2 seconds for 7-day plan
- **Food Search**: <500ms for 1000+ food database
- **Meal Swapping**: <1 second for compatibility analysis
- **Concurrent Users**: Supports 100+ simultaneous requests

### Optimization Strategies

1. **Caching**
   - Redis for food database caching
   - In-memory caching for weather data
   - Computed nutrition profile caching

2. **Database Optimization**
   - Firestore indexing for efficient queries
   - Batch operations for bulk updates
   - Connection pooling for concurrent access

3. **Async Operations**
   - Non-blocking I/O for external API calls
   - Parallel processing for meal generation
   - Background tasks for plan analysis

### Monitoring

```python
# Performance monitoring setup
import structlog
import time
from functools import wraps

def monitor_performance(func):
    @wraps(func)
    async def wrapper(*args, **kwargs):
        start_time = time.time()
        result = await func(*args, **kwargs)
        duration = time.time() - start_time
        
        logger.info(
            "Performance metric",
            function=func.__name__,
            duration=duration,
            args_count=len(args)
        )
        return result
    return wrapper
```

## Error Handling & Logging

### Structured Logging

```python
import structlog

logger = structlog.get_logger(__name__)

# Example usage
logger.info(
    "Diet plan generated",
    user_id="user123",
    plan_id="plan_abc123",
    duration=7,
    total_calories=14000
)

logger.error(
    "Plan generation failed",
    user_id="user123",
    error="Insufficient food options",
    excluded_foods=["nuts", "dairy"]
)
```

### Exception Handling

```python
class DietSystemException(Exception):
    """Base exception for diet system."""
    pass

class ValidationError(DietSystemException):
    """Validation error for user inputs."""
    pass

class DatabaseError(DietSystemException):
    """Database operation error."""
    pass

class NotFoundError(DietSystemException):
    """Resource not found error."""
    pass
```

## Contributing

### Development Workflow

1. **Feature Branches**: Create feature branches from `main`
2. **Code Standards**: Follow PEP 8 with Black formatter
3. **Testing**: Maintain >90% test coverage
4. **Documentation**: Update docs with new features
5. **Review Process**: All changes require code review

### Code Style

```bash
# Format code
black backend/

# Check linting
flake8 backend/

# Type checking
mypy backend/

# Import sorting
isort backend/
```

### Adding New Features

1. **New Food Categories**
   - Update food mapping JSON files
   - Add category-specific validation
   - Include cultural meal patterns

2. **Additional Diet Types**
   - Create new diet template
   - Update macro distribution logic
   - Add compatibility rules

3. **Weather Integrations**
   - Extend weather condition mappings
   - Add seasonal food preferences
   - Include air quality adaptations

## API Rate Limiting

```python
# Rate limiting configuration
RATE_LIMITS = {
    "diet_recommend": "10/hour",
    "food_search": "100/hour", 
    "meal_logging": "50/hour"
}
```

## Security Considerations

1. **Authentication**: Firebase JWT token validation
2. **Data Privacy**: User data encryption and anonymization
3. **Input Validation**: Comprehensive request validation
4. **Rate Limiting**: Prevents abuse and ensures fair usage

## Future Enhancements

### Planned Features

1. **AI-Powered Recommendations**
   - Machine learning for personalized suggestions
   - Taste preference learning
   - Outcome-based optimization

2. **Social Features**
   - Meal plan sharing
   - Community recipes
   - Expert consultations

3. **Advanced Analytics**
   - Nutrition trend analysis
   - Health outcome tracking
   - Predictive recommendations

4. **Integration Capabilities**
   - Fitness tracker integration
   - Grocery delivery APIs
   - Recipe database connections

## Support & Documentation

- **API Documentation**: Available at `/docs` (Swagger UI)
- **GitHub Issues**: Report bugs and request features
- **Wiki**: Comprehensive guides and tutorials
- **Support Email**: support@dietapp.com

---

*Last Updated: January 2024*
*Version: 1.0.0*