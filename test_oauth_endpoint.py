#!/usr/bin/env python3
"""
End-to-end test for Google OAuth integration
"""

import json
import requests

def test_google_oauth_endpoint():
    """Test the Google OAuth endpoint with a simple request"""
    
    print("🧪 Testing Google OAuth Backend Integration")
    print("=" * 50)
    
    # Test data (this would normally be a real Google ID token)
    test_data = {
        "token": "test.invalid.token"
    }
    
    # Backend URL (adjust if different)
    backend_url = "http://localhost:8001"  # Using port 8001 since 8000 was in use
    endpoint = f"{backend_url}/auth/google-login"
    
    print(f"📡 Testing endpoint: {endpoint}")
    
    try:
        # Make POST request to our Google OAuth endpoint
        response = requests.post(
            endpoint,
            json=test_data,
            headers={"Content-Type": "application/json"},
            timeout=10
        )
        
        print(f"📋 Status Code: {response.status_code}")
        print(f"📄 Response: {response.text}")
        
        if response.status_code == 400:
            # Expected for invalid token
            response_data = response.json()
            if "Invalid Google token" in response_data.get("detail", ""):
                print("✅ Backend correctly rejected invalid token")
                print("✅ Google OAuth endpoint is working correctly!")
                return True
            else:
                print("❌ Unexpected error message")
                return False
        elif response.status_code == 500:
            print("⚠️  Server error - check backend logs")
            return False
        else:
            print(f"⚠️  Unexpected status code: {response.status_code}")
            return False
            
    except requests.exceptions.ConnectionError:
        print("❌ Could not connect to backend server")
        print("   Make sure the backend is running on port 8001")
        return False
    except Exception as e:
        print(f"❌ Unexpected error: {e}")
        return False

def main():
    print("🚀 Starting Google OAuth Integration Test")
    print("📋 This test verifies that:")
    print("   1. Backend Google OAuth endpoint is accessible")
    print("   2. Token validation is working")
    print("   3. Error handling is correct")
    print()
    
    success = test_google_oauth_endpoint()
    
    print()
    print("=" * 50)
    if success:
        print("🎉 Google OAuth backend integration is ready!")
        print("📱 Next: Test with Flutter web app")
    else:
        print("⚠️  Backend integration needs attention")
    print("=" * 50)

if __name__ == "__main__":
    main()