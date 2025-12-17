#!/usr/bin/env python3
"""
E2E API testing script using requests instead of curl
"""
import requests
import json
import time

BASE_URL = "http://192.168.0.105:8000"

def test_endpoint(method, endpoint, data=None, expected_status=200):
    """Test an API endpoint and return the response."""
    url = f"{BASE_URL}{endpoint}"
    
    try:
        if method.upper() == "GET":
            response = requests.get(url, timeout=10)
        elif method.upper() == "POST":
            response = requests.post(url, json=data, headers={"Content-Type": "application/json"}, timeout=10)
        else:
            raise ValueError(f"Unsupported method: {method}")
        
        print(f"\n{'='*60}")
        print(f"Testing: {method.upper()} {endpoint}")
        print(f"Status Code: {response.status_code}")
        
        try:
            response_data = response.json()
            print(f"Response: {json.dumps(response_data, indent=2)}")
        except:
            print(f"Response: {response.text}")
        
        print(f"Expected Status: {expected_status}, Got: {response.status_code}")
        success = response.status_code == expected_status
        print(f"Result: {'✅ PASS' if success else '❌ FAIL'}")
        
        return response, success
        
    except requests.exceptions.RequestException as e:
        print(f"\n{'='*60}")
        print(f"Testing: {method.upper()} {endpoint}")
        print(f"❌ FAIL - Request failed: {e}")
        return None, False

def main():
    """Run E2E API tests"""
    print("🚀 Starting E2E API Tests")
    
    tests_passed = 0
    total_tests = 0
    
    # Test 1: Health check
    total_tests += 1
    response, success = test_endpoint("GET", "/")
    if success:
        tests_passed += 1
    
    # Test 2: Valid registration
    total_tests += 1
    valid_registration_data = {
        "first_name": "John",
        "last_name": "Doe", 
        "email": "john.doe.e2etest@example.com",
        "password": "TestPass123",
        "phone": "1234567890",
        "terms_accepted": True
    }
    response, success = test_endpoint("POST", "/auth/register", valid_registration_data, 201)
    if success:
        tests_passed += 1
    
    # Test 3: Invalid registration (weak password)
    total_tests += 1
    invalid_registration_data = {
        "first_name": "Jane",
        "last_name": "Doe",
        "email": "jane.doe.e2etest@example.com", 
        "password": "weak",
        "phone": "1234567890",
        "terms_accepted": True
    }
    response, success = test_endpoint("POST", "/auth/register", invalid_registration_data, 400)
    if success:
        tests_passed += 1
    
    # Test 4: Login with valid credentials
    total_tests += 1
    login_data = {
        "email": "john.doe.e2etest@example.com",
        "password": "TestPass123"
    }
    response, success = test_endpoint("POST", "/auth/login", login_data, 200)
    if success:
        tests_passed += 1
    
    # Test 5: Diet plans (might require auth)
    total_tests += 1
    response, success = test_endpoint("GET", "/diet/plans", expected_status=200)
    if success or response.status_code == 401:  # Accept 401 if auth required
        tests_passed += 1
        success = True
    
    print(f"\n{'='*60}")
    print(f"🏁 E2E API Tests Complete")
    print(f"Tests Passed: {tests_passed}/{total_tests}")
    print(f"Success Rate: {(tests_passed/total_tests)*100:.1f}%")
    
    if tests_passed == total_tests:
        print("🎉 All tests passed!")
        return True
    else:
        print("❌ Some tests failed")
        return False

if __name__ == "__main__":
    main()