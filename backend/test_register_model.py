#!/usr/bin/env python3
"""Test the RegisterRequest model validation."""

import json
from models.auth_models import RegisterRequest

def test_register_model():
    """Test the RegisterRequest model with first_name and last_name."""
    
    # Test data
    test_data = {
        "first_name": "John",
        "last_name": "Doe",
        "email": "john.doe.test@example.com",
        "password": "TestPass123",
        "phone": "1234567890",
        "terms_accepted": True
    }
    
    try:
        print("Testing RegisterRequest model...")
        request = RegisterRequest(**test_data)
        print(f"✅ Model validation successful!")
        print(f"Full name computed: {request.full_name}")
        print(f"Email: {request.email}")
        print(f"Phone: {request.phone}")
        print(f"Terms accepted: {request.terms_accepted}")
        
        # Test JSON serialization
        json_data = request.model_dump()
        print(f"✅ JSON serialization successful!")
        print(f"JSON: {json.dumps(json_data, indent=2)}")
        
        return True
        
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

if __name__ == "__main__":
    success = test_register_model()
    exit(0 if success else 1)