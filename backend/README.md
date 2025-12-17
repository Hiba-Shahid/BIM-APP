# BIM Nutrition App - Python Backend

A comprehensive Python backend with Firebase integration for the BIM (Body Intelligence & Meals) nutrition tracking application.

## 🏗️ Project Structure

```
backend/
├── config/                 # Firebase configuration and app settings
│   ├── firebase_config.py  # Firebase Admin SDK initialization
│   ├── settings.py         # Application configuration
│   └── __init__.py
├── models/                 # Pydantic data models
│   ├── user_model.py       # User authentication models
│   ├── profile_model.py    # User profile and preferences
│   ├── food_model.py       # Food items and nutrition data
│   ├── meal_model.py       # Meal tracking and logging
│   ├── diet_plan_model.py  # Diet plans and meal planning
│   ├── daily_log_model.py  # Daily health and nutrition logs
│   ├── additional_models.py # Images, weather cache, etc.
│   └── __init__.py
├── services/               # Firebase service layer
│   ├── base_service.py     # Base CRUD operations
│   ├── user_service.py     # User management
│   ├── food_service.py     # Food database operations
│   └── __init__.py
├── utils/                  # Helper functions and utilities
│   ├── exceptions.py       # Custom exception classes
│   ├── validators.py       # Data validation utilities
│   ├── helpers.py          # General helper functions
│   ├── storage.py          # Firebase Storage operations
│   └── __init__.py
├── migrations/             # Database migration scripts
│   ├── 001_initial_setup.py    # Firebase setup and collections
│   ├── 002_seed_food_database.py # Food database seeding
│   ├── migration_runner.py     # Migration management
│   └── __init__.py
├── requirements.txt        # Python dependencies
├── .env.example           # Environment variables template
├── __init__.py            # Package initialization
└── README.md              # This file
```

## 🚀 Features

### 🔥 Firebase Integration
- **Firebase Authentication** - User registration, login, and session management
- **Firestore Database** - NoSQL document database with real-time sync
- **Firebase Storage** - Secure file storage for images and media
- **Security Rules** - Granular access control and data validation

### 📊 Data Models & Validation
- **Pydantic Models** - Type-safe data validation and serialization
- **User Management** - Profiles, preferences, and authentication
- **Nutrition Database** - Comprehensive food items with USDA data
- **Meal Tracking** - Detailed meal logging with nutritional analysis
- **Diet Planning** - Customizable meal plans and nutrition targets
- **Health Logging** - Daily metrics, vitals, and progress tracking

### 🛠️ Service Layer
- **CRUD Operations** - Complete database interaction layer
- **Query Builders** - Complex searches and filtering
- **Batch Operations** - Efficient bulk data operations
- **Transaction Support** - Data consistency and integrity
- **Error Handling** - Comprehensive exception management

### 🔧 Utilities & Helpers
- **Nutrition Calculations** - BMI, BMR, TDEE, macro targets
- **Unit Conversions** - Metric/imperial conversions
- **File Management** - Image upload, processing, and storage
- **Data Validation** - Input sanitization and validation
- **Security Utilities** - Hashing, tokens, and encryption

### 📈 Migration System
- **Database Setup** - Initial collection creation and indexing
- **Data Seeding** - Food database population with USDA data
- **Migration Management** - Version control for database changes
- **Backup & Restore** - Data protection and recovery tools

## 🔧 Setup Instructions

### Prerequisites
- Python 3.9+
- Firebase Project
- Firebase Admin SDK Service Account Key

### 1. Install Dependencies
```bash
cd backend
pip install -r requirements.txt
```

### 2. Firebase Project Setup

1. Create a new Firebase project at [Firebase Console](https://console.firebase.google.com)

2. Enable the following services:
   - Authentication (Email/Password, Google, etc.)
   - Firestore Database
   - Storage

3. Generate a service account key:
   - Go to Project Settings > Service Accounts
   - Click "Generate new private key"
   - Save the JSON file as `config/firebase-key.json`

4. Configure Firebase Storage:
   - Set up CORS rules for web access
   - Configure security rules for file access

### 3. Environment Configuration

1. Copy the environment template:
```bash
cp .env.example .env
```

2. Fill in your Firebase configuration:
```env
FIREBASE_PROJECT_ID=your-project-id
FIREBASE_STORAGE_BUCKET=your-project-id.appspot.com
FIREBASE_KEY_PATH=config/firebase-key.json
```

### 4. Initialize Database

Run the initial setup to create collections and indexes:

```bash
# Initialize backend and create collections
python -m backend init

# Run database migrations
python -m backend migrate

# Seed food database with sample data
python -m backend seed
```

### 5. Verify Setup

Test the backend connection:

```python
from backend import initialize_backend

# Test Firebase connection
success = initialize_backend()
print(f"Backend initialized: {success}")
```

## 🗄️ Database Schema

### Collections Structure

```
users/                    # User authentication data
├── {uid}/               # Firebase Auth UID
│   ├── email            # User email
│   ├── display_name     # Display name
│   ├── role             # User role (user, premium, admin)
│   └── ...

profiles/                 # Detailed user profiles
├── {profile_id}/        # Auto-generated ID
│   ├── user_id          # Reference to users collection
│   ├── personal_info    # Name, age, gender, etc.
│   ├── physical_data    # Height, weight, activity level
│   ├── goals            # Health and fitness goals
│   ├── dietary_info     # Diet type, allergies, restrictions
│   └── ...

food_items/               # Nutrition database
├── {food_id}/           # Generated from food name
│   ├── name             # Food name
│   ├── category         # Food category
│   ├── nutrition_per_100g # Nutritional information
│   ├── serving_sizes    # Common serving sizes
│   ├── verified         # Data verification status
│   └── ...

meals/                    # Meal tracking
├── {meal_id}/           # Auto-generated ID
│   ├── user_id          # User reference
│   ├── meal_type        # Breakfast, lunch, dinner, snack
│   ├── meal_date        # Date of meal
│   ├── foods[]          # Array of food entries
│   ├── totals           # Calculated nutrition totals
│   └── ...

diet_plans/               # Meal planning
├── {plan_id}/           # Auto-generated ID
│   ├── user_id          # User reference
│   ├── plan_type        # Weight loss, gain, maintenance
│   ├── duration_days    # Plan length
│   ├── days[]           # Daily meal plans
│   └── ...

daily_logs/               # Daily health tracking
├── {log_id}/            # Date-based ID (YYYYMMDD)
│   ├── user_id          # User reference
│   ├── log_date         # Date of log
│   ├── nutrition_summary # Daily nutrition totals
│   ├── water_intake     # Water consumption
│   ├── exercise_sessions # Exercise activities
│   ├── vital_signs      # Weight, BP, etc.
│   └── ...
```

### Required Firestore Indexes

Create these composite indexes in the Firebase Console:

```javascript
// meals collection
{ user_id: "ASC", meal_date: "DESC" }
{ user_id: "ASC", meal_type: "ASC", meal_date: "DESC" }

// daily_logs collection
{ user_id: "ASC", log_date: "DESC" }

// food_items collection
{ category: "ASC", verified: "ASC", name: "ASC" }

// diet_plans collection
{ user_id: "ASC", status: "ASC", created_at: "DESC" }

// food_images collection
{ user_id: "ASC", image_type: "ASC", uploaded_at: "DESC" }
```

## 🔒 Security Rules

The backend generates Firestore security rules ensuring:
- Users can only access their own data
- Food database is read-only for users, write-only for admins
- Proper authentication is required for all operations
- Data validation at the database level

Deploy security rules:
```bash
firebase deploy --only firestore:rules
```

## 🧪 Usage Examples

### User Management
```python
from backend.services import user_service
from backend.models import UserCreateModel

# Create new user
user_data = UserCreateModel(
    email="user@example.com",
    display_name="John Doe",
    phone_number="+1234567890"
)
user = await user_service.create_user(user_data)

# Get user by ID
user = await user_service.get_user_by_uid("firebase_auth_uid")

# Update user
updates = UserUpdateModel(display_name="Jane Doe")
updated_user = await user_service.update_user("uid", updates)
```

### Food Database Operations
```python
from backend.services import food_service
from backend.models import FoodCreateModel, NutritionModel, ServingSizeModel

# Create food item
nutrition = NutritionModel(
    calories=52, protein_g=0.3, carbohydrates_g=14,
    fiber_g=2.4, sugars_g=10.4, fat_g=0.2
)

serving_sizes = [
    ServingSizeModel(unit="pieces", amount=1, grams=182, description="1 medium apple")
]

food_data = FoodCreateModel(
    name="Apple, Red Delicious",
    category="fruits",
    nutrition_per_100g=nutrition,
    serving_sizes=serving_sizes
)

food = await food_service.create_food_item(food_data)

# Search foods
search = FoodSearchModel(query="apple", limit=10)
results = await food_service.search_foods(search)
```

### Nutrition Calculations
```python
from backend.utils import (
    calculate_bmi, calculate_bmr, calculate_tdee, 
    calculate_calorie_target, calculate_macros
)

# Calculate BMI
bmi = calculate_bmi(weight_kg=75, height_cm=175)  # Returns: 24.5

# Calculate BMR (Basal Metabolic Rate)
bmr = calculate_bmr(weight_kg=75, height_cm=175, age=30, gender="male")

# Calculate TDEE (Total Daily Energy Expenditure)
tdee = calculate_tdee(bmr=1750, activity_level="moderately_active")

# Calculate calorie target for goals
calorie_target = calculate_calorie_target(
    weight_kg=75, height_cm=175, age=30, gender="male",
    activity_level="moderately_active", goal="lose_weight"
)

# Calculate macro targets
macros = calculate_macros(calories=2000, protein_pct=30, carb_pct=40, fat_pct=30)
```

### File Upload
```python
from backend.utils import storage_manager, validate_image_file

# Validate and upload image
validate_image_file("photo.jpg", "image/jpeg", file_size_bytes)

upload_result = await storage_manager.upload_file(
    file_data=image_file,
    filename="meal_photo.jpg",
    content_type="image/jpeg",
    folder="images/meals",
    user_id="user_123"
)

# Get signed download URL
download_url = storage_manager.get_signed_url(
    storage_path=upload_result['storage_path'],
    expires_in_hours=24
)
```

## 📊 Migration Management

### Running Migrations
```bash
# Check migration status
python -m backend.migrations.migration_runner status

# Run all pending migrations
python -m backend.migrations.migration_runner up

# Run specific migration
python -m backend.migrations.migration_runner up 001_initial_setup

# Rollback migration (if supported)
python -m backend.migrations.migration_runner rollback 002_seed_food_database
```

### Creating New Migrations
```python
# Create new migration file: 003_your_migration.py

async def run():
    """Main migration function."""
    # Your migration code here
    pass

async def rollback():
    """Rollback function (optional)."""
    # Your rollback code here
    pass
```

## 🛠️ Development

### Code Structure
- **Models**: Pydantic models for data validation and serialization
- **Services**: Database operation layer with CRUD operations
- **Utils**: Helper functions for calculations, validation, and file handling
- **Migrations**: Database schema and data management scripts

### Adding New Features

1. **Define Models**: Create Pydantic models in `models/`
2. **Create Services**: Implement database operations in `services/`
3. **Add Utilities**: Create helper functions in `utils/`
4. **Write Migrations**: Add setup scripts in `migrations/`
5. **Test Integration**: Verify with existing Flutter app

### Error Handling
```python
from backend.utils.exceptions import ValidationError, NotFoundError

try:
    user = await user_service.get_user_by_uid("invalid_uid")
except NotFoundError as e:
    logger.error(f"User not found: {e.message}")
except ValidationError as e:
    logger.error(f"Validation error: {e.message}")
```

## 🔐 Security Best Practices

1. **Environment Variables**: Never commit sensitive data
2. **Firebase Rules**: Implement strict access controls
3. **Input Validation**: Validate all user inputs with Pydantic
4. **Error Handling**: Don't expose internal errors to clients
5. **File Uploads**: Validate file types and sizes
6. **Rate Limiting**: Implement request rate limiting in production
7. **Logging**: Use structured logging for security monitoring

## 🚀 Deployment

### Production Setup

1. **Environment Configuration**:
```env
ENVIRONMENT=production
DEBUG=false
LOG_LEVEL=WARNING
FIREBASE_CREDENTIALS={"type": "service_account", ...}  # JSON string
```

2. **Firebase Configuration**:
- Deploy security rules: `firebase deploy --only firestore:rules`
- Create composite indexes: `firebase deploy --only firestore:indexes`
- Configure CORS for Storage
- Set up backup schedules

3. **Monitoring & Logging**:
- Configure structured logging
- Set up error tracking (Sentry)
- Monitor Firebase usage and costs
- Implement health checks

### Performance Optimization

1. **Database Queries**:
- Use appropriate indexes
- Implement pagination for large datasets
- Use batch operations for bulk updates
- Cache frequently accessed data

2. **File Storage**:
- Compress images before upload
- Use appropriate file formats
- Implement CDN for faster access
- Clean up unused files regularly

## 📚 API Documentation

The backend provides a complete service layer for:

### User Management
- User registration and authentication
- Profile management and preferences
- Role-based access control
- Session management

### Nutrition Database
- Food item CRUD operations
- Nutritional data validation
- Search and filtering
- USDA data integration

### Meal Tracking
- Meal logging and editing
- Nutritional analysis
- Meal history and statistics
- Food portion calculations

### Diet Planning
- Custom diet plan creation
- Meal plan templates
- Goal-based recommendations
- Progress tracking

### Health Monitoring
- Daily health metrics
- Vital signs tracking
- Progress photos
- Trend analysis

### File Management
- Image upload and processing
- Storage organization
- Access control
- CDN integration

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature-name`
3. Make your changes and add tests
4. Follow PEP 8 style guidelines
5. Submit a pull request

### Development Environment
```bash
# Install development dependencies
pip install -r requirements.txt

# Run tests
python -m pytest tests/

# Code formatting
black backend/
flake8 backend/

# Type checking
mypy backend/
```

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🆘 Support

For support and questions:
- Create an issue in the GitHub repository
- Check the documentation and examples
- Review Firebase documentation for service-specific issues

## 🔄 Changelog

### v1.0.0 (Current)
- ✅ Complete Firebase integration
- ✅ Comprehensive data models
- ✅ User and food management services
- ✅ Migration system
- ✅ File upload and storage
- ✅ Nutrition calculations
- ✅ Security rules and validation
- ✅ Documentation and examples

### Future Releases
- 🚀 Additional service implementations
- 🚀 Advanced analytics and reporting
- 🚀 Machine learning integration
- 🚀 External API integrations
- 🚀 Real-time notifications
- 🚀 Advanced caching and optimization