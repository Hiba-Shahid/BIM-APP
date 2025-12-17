"""
Configuration module initialization.
Provides easy access to Supabase and application settings.
"""
# Firebase config removed - using Supabase
from .settings import get_settings

# Database access now handled directly via Supabase client
# See utils/supabase_auth.py for database operations

def get_bucket():
    """Get Firebase Storage bucket."""
    config = get_firebase_config()
    return config.bucket

def get_auth():
    """Get Firebase Auth client."""
    config = get_firebase_config()
    return config.auth

__all__ = [
    'get_firestore_client',
    'get_firebase_config',
    'get_db',
    'get_bucket', 
    'get_auth',
    'get_settings'
]