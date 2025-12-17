#!/usr/bin/env python3
"""
Test script to identify which model is causing recursion issues.
"""

print("Testing basic imports...")

try:
    print("1. Testing config import...")
    from config import get_settings
    print("✓ Config imported successfully")
except Exception as e:
    print(f"✗ Config import failed: {e}")
    exit(1)

try:
    print("2. Testing models import...")
    from models import profile_model
    print("✓ Profile models imported successfully")
except Exception as e:
    print(f"✗ Profile models import failed: {e}")
    exit(1)

try:
    print("3. Testing additional models import...")
    from models import additional_models
    print("✓ Additional models imported successfully")
except Exception as e:
    print(f"✗ Additional models import failed: {e}")
    exit(1)

try:
    print("4. Testing profile requests import...")
    from models import profile_requests
    print("✓ Profile requests imported successfully")
except Exception as e:
    print(f"✗ Profile requests import failed: {e}")
    exit(1)

print("All basic imports successful!")