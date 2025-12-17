"""
BIM Nutrition App Backend
A comprehensive Python backend with Firebase integration for nutrition tracking,
meal planning, and health monitoring.

Features:
- Firebase Authentication integration
- Firestore database with comprehensive data models
- Firebase Storage for image management
- Food nutrition database with USDA data
- Meal tracking and diet planning
- Daily health logging
- Weather integration
- Image upload and processing
- Data validation and error handling
- Migration system for database management
"""

__version__ = "1.0.0"
__author__ = "BIM Development Team"
__description__ = "Firebase-powered nutrition tracking backend"

# Core imports
from .config import (
    get_firebase_config,
    get_db,
    get_bucket,
    get_auth,
    get_settings
)

# Create aliases for backward compatibility
firebase_config = get_firebase_config()
db = get_db()
bucket = get_bucket()
firebase_auth = get_auth()
settings = get_settings()

from .models import *  # Import all models

from .services import (
    user_service,
    food_service
)

from .utils import (
    generate_unique_id,
    calculate_bmi,
    calculate_bmr,
    calculate_tdee,
    calculate_calorie_target,
    storage_manager
)

from .migrations import (
    MigrationRunner,
    migrate_up,
    migrate_status
)

# Package metadata
__all__ = [
    # Version info
    "__version__",
    "__author__", 
    "__description__",
    
    # Configuration
    "firebase_config",
    "db",
    "bucket",
    "firebase_auth",
    "settings",
    
    # Services
    "user_service",
    "food_service",
    
    # Utilities
    "generate_unique_id",
    "calculate_bmi",
    "calculate_bmr", 
    "calculate_tdee",
    "calculate_calorie_target",
    "storage_manager",
    
    # Migrations
    "MigrationRunner",
    "migrate_up",
    "migrate_status"
]

# Initialize logging
import structlog
import sys

# Configure structured logging
structlog.configure(
    processors=[
        structlog.stdlib.filter_by_level,
        structlog.stdlib.add_logger_name,
        structlog.stdlib.add_log_level,
        structlog.stdlib.PositionalArgumentsFormatter(),
        structlog.processors.TimeStamper(fmt="iso"),
        structlog.processors.StackInfoRenderer(),
        structlog.processors.format_exc_info,
        structlog.processors.UnicodeDecoder(),
        structlog.processors.JSONRenderer()
    ],
    context_class=dict,
    logger_factory=structlog.stdlib.LoggerFactory(),
    wrapper_class=structlog.stdlib.BoundLogger,
    cache_logger_on_first_use=True,
)

logger = structlog.get_logger()

def initialize_backend():
    """Initialize the backend services and verify connections."""
    try:
        # Test Firebase connection
        logger.info("Initializing BIM Nutrition Backend...")
        
        # Verify Firebase configuration
        if firebase_config.db:
            logger.info("✓ Firebase Firestore connected")
        else:
            logger.error("✗ Firebase Firestore connection failed")
            return False
        
        if firebase_config.bucket:
            logger.info("✓ Firebase Storage connected")
        else:
            logger.error("✗ Firebase Storage connection failed")
            return False
        
        logger.info("✓ BIM Nutrition Backend initialized successfully")
        logger.info(f"✓ Version: {__version__}")
        logger.info(f"✓ Environment: {settings.environment}")
        
        return True
        
    except Exception as e:
        logger.error(f"✗ Backend initialization failed: {str(e)}")
        return False

# Auto-initialize when imported
if __name__ != "__main__":
    try:
        initialize_backend()
    except Exception as e:
        logger.error(f"Auto-initialization failed: {str(e)}")

# CLI entry point
if __name__ == "__main__":
    import asyncio
    import argparse
    
    parser = argparse.ArgumentParser(description="BIM Nutrition Backend CLI")
    parser.add_argument('command', choices=['init', 'migrate', 'seed'], 
                       help='Command to run')
    parser.add_argument('--target', help='Target for migration commands')
    
    args = parser.parse_args()
    
    if args.command == 'init':
        # Run initial setup
        from .migrations import migrate_up
        logger.info("Running initial setup...")
        success = initialize_backend()
        if success:
            logger.info("Backend initialization completed successfully")
        else:
            logger.error("Backend initialization failed")
            sys.exit(1)
    
    elif args.command == 'migrate':
        # Run migrations
        if args.target == 'status':
            asyncio.run(migrate_status())
        else:
            asyncio.run(migrate_up(args.target))
    
    elif args.command == 'seed':
        # Seed database
        from .migrations.seed_food_database import seed_food_database
        logger.info("Seeding food database...")
        asyncio.run(seed_food_database())
        logger.info("Database seeding completed")

print(f"""
🥗 BIM Nutrition Backend v{__version__}
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

A comprehensive Firebase-powered backend for nutrition tracking,
meal planning, and health monitoring.

🔥 Firebase Integration:
   • Authentication & User Management
   • Firestore NoSQL Database  
   • Storage for Images & Files

📊 Features:
   • Nutrition Database (USDA + Custom)
   • Meal Tracking & Diet Planning
   • Daily Health Logging
   • Image Upload & Processing
   • Weather Data Integration
   • Data Migration System

🛠️ Usage:
   python -m backend init     # Initialize backend
   python -m backend migrate  # Run migrations
   python -m backend seed     # Seed database

📚 Documentation:
   See README.md for detailed setup and API documentation.

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
""")