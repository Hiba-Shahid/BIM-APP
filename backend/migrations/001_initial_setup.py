"""
Initial Firebase setup and collection creation script.
Run this script to set up the Firebase project with initial collections,
indexes, and security rules.
"""
import asyncio
import json
from datetime import datetime
from typing import Dict, Any
import structlog

from ..config import db, firebase_config
from ..utils.exceptions import DatabaseError

logger = structlog.get_logger()


async def create_collections():
    """Create initial Firestore collections with sample documents."""
    
    collections = [
        'users',
        'profiles', 
        'food_items',
        'meals',
        'diet_plans',
        'daily_logs',
        'food_images',
        'weather_cache'
    ]
    
    try:
        for collection_name in collections:
            # Create collection with a placeholder document (will be deleted)
            collection_ref = db.collection(collection_name)
            placeholder_doc = {
                'placeholder': True,
                'created_at': datetime.utcnow(),
                'description': f'Placeholder document for {collection_name} collection'
            }
            
            doc_ref = collection_ref.document('_placeholder')
            doc_ref.set(placeholder_doc)
            
            logger.info(f"Created collection: {collection_name}")
        
        logger.info("All collections created successfully")
        return True
        
    except Exception as e:
        logger.error(f"Error creating collections: {str(e)}")
        raise DatabaseError(f"Failed to create collections: {str(e)}")


async def create_indexes():
    """Create composite indexes for efficient queries."""
    
    # Note: Firestore indexes are typically created through the Firebase Console
    # or using the Firebase CLI. This function documents the indexes needed.
    
    indexes_needed = [
        {
            'collection': 'meals',
            'fields': [
                {'field': 'user_id', 'order': 'ASCENDING'},
                {'field': 'meal_date', 'order': 'DESCENDING'}
            ]
        },
        {
            'collection': 'meals', 
            'fields': [
                {'field': 'user_id', 'order': 'ASCENDING'},
                {'field': 'meal_type', 'order': 'ASCENDING'},
                {'field': 'meal_date', 'order': 'DESCENDING'}
            ]
        },
        {
            'collection': 'daily_logs',
            'fields': [
                {'field': 'user_id', 'order': 'ASCENDING'},
                {'field': 'log_date', 'order': 'DESCENDING'}
            ]
        },
        {
            'collection': 'food_items',
            'fields': [
                {'field': 'category', 'order': 'ASCENDING'},
                {'field': 'verified', 'order': 'ASCENDING'},
                {'field': 'name', 'order': 'ASCENDING'}
            ]
        },
        {
            'collection': 'diet_plans',
            'fields': [
                {'field': 'user_id', 'order': 'ASCENDING'},
                {'field': 'status', 'order': 'ASCENDING'},
                {'field': 'created_at', 'order': 'DESCENDING'}
            ]
        },
        {
            'collection': 'food_images',
            'fields': [
                {'field': 'user_id', 'order': 'ASCENDING'},
                {'field': 'image_type', 'order': 'ASCENDING'},
                {'field': 'uploaded_at', 'order': 'DESCENDING'}
            ]
        },
        {
            'collection': 'weather_cache',
            'fields': [
                {'field': 'location_key', 'order': 'ASCENDING'},
                {'field': 'date', 'order': 'ASCENDING'},
                {'field': 'expires_at', 'order': 'ASCENDING'}
            ]
        }
    ]
    
    logger.info("Indexes to be created:")
    for index in indexes_needed:
        logger.info(f"Collection: {index['collection']}")
        for field in index['fields']:
            logger.info(f"  - {field['field']} ({field['order']})")
    
    logger.info("Note: Create these indexes using Firebase Console or CLI")
    return indexes_needed


def generate_security_rules() -> str:
    """Generate Firestore security rules."""
    
    rules = """
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Helper functions
    function isAuthenticated() {
      return request.auth != null;
    }
    
    function isOwner(userId) {
      return request.auth.uid == userId;
    }
    
    function isAdmin() {
      return isAuthenticated() && 
             get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    
    // Users collection - users can read/write their own data
    match /users/{userId} {
      allow read, write: if isAuthenticated() && 
                            (isOwner(userId) || isAdmin());
    }
    
    // Profiles collection - users can read/write their own profiles
    match /profiles/{profileId} {
      allow read, write: if isAuthenticated() && 
                            (isOwner(resource.data.user_id) || isAdmin());
    }
    
    // Food items collection - read by all authenticated users, write by admins
    match /food_items/{foodId} {
      allow read: if isAuthenticated();
      allow write: if isAdmin();
    }
    
    // Meals collection - users can read/write their own meals
    match /meals/{mealId} {
      allow read, write: if isAuthenticated() && 
                            (isOwner(resource.data.user_id) || isAdmin());
      allow create: if isAuthenticated() && isOwner(request.resource.data.user_id);
    }
    
    // Diet plans collection - users can read/write their own plans
    match /diet_plans/{planId} {
      allow read, write: if isAuthenticated() && 
                            (isOwner(resource.data.user_id) || isAdmin());
      allow create: if isAuthenticated() && isOwner(request.resource.data.user_id);
    }
    
    // Daily logs collection - users can read/write their own logs
    match /daily_logs/{logId} {
      allow read, write: if isAuthenticated() && 
                            (isOwner(resource.data.user_id) || isAdmin());
      allow create: if isAuthenticated() && isOwner(request.resource.data.user_id);
    }
    
    // Food images collection - users can read/write their own images
    match /food_images/{imageId} {
      allow read, write: if isAuthenticated() && 
                            (isOwner(resource.data.user_id) || isAdmin());
      allow create: if isAuthenticated() && isOwner(request.resource.data.user_id);
    }
    
    // Weather cache - read by all authenticated users, write by system only
    match /weather_cache/{cacheId} {
      allow read: if isAuthenticated();
      allow write: if false; // Only backend services should write
    }
  }
}
"""
    
    return rules


async def setup_sample_data():
    """Create sample data for testing."""
    
    try:
        # Sample verified food items
        sample_foods = [
            {
                'food_id': 'apple_red_delicious',
                'name': 'Apple, Red Delicious',
                'category': 'fruits',
                'nutrition_per_100g': {
                    'calories': 52,
                    'protein_g': 0.3,
                    'carbohydrates_g': 14,
                    'fiber_g': 2.4,
                    'sugars_g': 10.4,
                    'fat_g': 0.2
                },
                'serving_sizes': [
                    {
                        'unit': 'pieces',
                        'amount': 1,
                        'grams': 182,
                        'description': '1 medium apple'
                    }
                ],
                'verified': True,
                'data_source': 'USDA',
                'search_terms': ['apple', 'red apple', 'delicious apple', 'fruit'],
                'created_at': datetime.utcnow(),
                'updated_at': datetime.utcnow()
            },
            {
                'food_id': 'banana_raw',
                'name': 'Banana, Raw',
                'category': 'fruits',
                'nutrition_per_100g': {
                    'calories': 89,
                    'protein_g': 1.1,
                    'carbohydrates_g': 23,
                    'fiber_g': 2.6,
                    'sugars_g': 12.2,
                    'fat_g': 0.3
                },
                'serving_sizes': [
                    {
                        'unit': 'pieces',
                        'amount': 1,
                        'grams': 118,
                        'description': '1 medium banana'
                    }
                ],
                'verified': True,
                'data_source': 'USDA',
                'search_terms': ['banana', 'raw banana', 'fruit'],
                'created_at': datetime.utcnow(),
                'updated_at': datetime.utcnow()
            },
            {
                'food_id': 'chicken_breast_skinless',
                'name': 'Chicken Breast, Skinless',
                'category': 'proteins',
                'nutrition_per_100g': {
                    'calories': 165,
                    'protein_g': 31,
                    'carbohydrates_g': 0,
                    'fiber_g': 0,
                    'sugars_g': 0,
                    'fat_g': 3.6
                },
                'serving_sizes': [
                    {
                        'unit': 'oz',
                        'amount': 3,
                        'grams': 85,
                        'description': '3 oz serving'
                    }
                ],
                'verified': True,
                'data_source': 'USDA',
                'search_terms': ['chicken', 'chicken breast', 'skinless chicken', 'protein'],
                'created_at': datetime.utcnow(),
                'updated_at': datetime.utcnow()
            }
        ]
        
        # Add sample foods to collection
        food_collection = db.collection('food_items')
        for food in sample_foods:
            food_collection.document(food['food_id']).set(food)
            logger.info(f"Created sample food: {food['name']}")
        
        logger.info("Sample data created successfully")
        return True
        
    except Exception as e:
        logger.error(f"Error creating sample data: {str(e)}")
        raise DatabaseError(f"Failed to create sample data: {str(e)}")


async def cleanup_placeholder_documents():
    """Remove placeholder documents created during collection setup."""
    
    collections = [
        'users',
        'profiles',
        'food_items', 
        'meals',
        'diet_plans',
        'daily_logs',
        'food_images',
        'weather_cache'
    ]
    
    try:
        for collection_name in collections:
            collection_ref = db.collection(collection_name)
            placeholder_doc = collection_ref.document('_placeholder')
            
            if placeholder_doc.get().exists:
                placeholder_doc.delete()
                logger.info(f"Removed placeholder document from {collection_name}")
        
        logger.info("Cleanup completed successfully")
        return True
        
    except Exception as e:
        logger.error(f"Error during cleanup: {str(e)}")
        return False


async def run_initial_setup():
    """Run complete initial Firebase setup."""
    
    logger.info("Starting Firebase initial setup...")
    
    try:
        # Step 1: Create collections
        logger.info("Step 1: Creating collections...")
        await create_collections()
        
        # Step 2: Document required indexes
        logger.info("Step 2: Documenting required indexes...")
        indexes = await create_indexes()
        
        # Step 3: Generate security rules
        logger.info("Step 3: Generating security rules...")
        rules = generate_security_rules()
        
        # Save security rules to file
        with open('firebase_security_rules.rules', 'w') as f:
            f.write(rules)
        logger.info("Security rules saved to firebase_security_rules.rules")
        
        # Save indexes to file  
        with open('firestore_indexes.json', 'w') as f:
            json.dump({'indexes': indexes}, f, indent=2, default=str)
        logger.info("Indexes configuration saved to firestore_indexes.json")
        
        # Step 4: Create sample data
        logger.info("Step 4: Creating sample data...")
        await setup_sample_data()
        
        # Step 5: Cleanup
        logger.info("Step 5: Cleaning up...")
        await cleanup_placeholder_documents()
        
        logger.info("Firebase initial setup completed successfully!")
        
        print("\n" + "="*60)
        print("FIREBASE SETUP COMPLETE")
        print("="*60)
        print("Next steps:")
        print("1. Deploy security rules using: firebase deploy --only firestore:rules")
        print("2. Create indexes using: firebase deploy --only firestore:indexes")
        print("3. Configure Firebase Storage bucket permissions")
        print("4. Set up environment variables for production")
        print("="*60)
        
        return True
        
    except Exception as e:
        logger.error(f"Setup failed: {str(e)}")
        raise DatabaseError(f"Initial setup failed: {str(e)}")


if __name__ == "__main__":
    # Run the setup
    asyncio.run(run_initial_setup())