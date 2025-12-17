#!/usr/bin/env python3
"""
Weather Service Test Script

Tests the weather tag generation logic and validates the weather service
structure without requiring external dependencies.
"""

import sys
import os

# Add the backend directory to Python path
sys.path.insert(0, '/home/sami/Desktop/bim-app/backend')

def test_weather_tags():
    """Test the weather tag generation logic."""
    try:
        # Import the tag generator directly to avoid Firebase dependencies
        from services.weather_service import WeatherTagGenerator
        
        print("🧪 Testing Weather Tag Generation...")
        
        # Test temperature tags
        temp_tests = [
            (35, ["hot"]),
            (25, ["warm"]),
            (17, ["moderate"]),
            (10, ["cool"]),
            (2, ["cold"])
        ]
        
        for temp, expected in temp_tests:
            result = WeatherTagGenerator.generate_temperature_tags(temp)
            assert result == expected, f"Temperature test failed: {temp}°C -> {result}, expected {expected}"
            print(f"✅ Temperature {temp}°C -> {result}")
        
        # Test humidity tags
        humidity_tests = [
            (80, ["humid"]),
            (25, ["dry"]),
            (50, ["comfortable"])
        ]
        
        for humidity, expected in humidity_tests:
            result = WeatherTagGenerator.generate_humidity_tags(humidity)
            assert result == expected, f"Humidity test failed: {humidity}% -> {result}, expected {expected}"
            print(f"✅ Humidity {humidity}% -> {result}")
        
        # Test condition tags
        condition_tests = [
            ("Clear", ["sunny"]),
            ("Clouds", ["cloudy"]),
            ("Rain", ["rainy"]),
            ("Snow", ["snowy"]),
            ("Thunderstorm", ["stormy"])
        ]
        
        for condition, expected in condition_tests:
            result = WeatherTagGenerator.generate_condition_tags(condition)
            assert result == expected, f"Condition test failed: {condition} -> {result}, expected {expected}"
            print(f"✅ Condition '{condition}' -> {result}")
        
        # Test combined tags
        combined_tests = [
            (30, 80, "Clear", ["hot", "humid", "sunny", "hot_humid"]),
            (5, 30, "Snow", ["cold", "dry", "snowy", "cold_dry"]),
            (22, 50, "Clear", ["warm", "comfortable", "sunny", "perfect"]),
            (40, 60, "Clear", ["hot", "comfortable", "sunny", "extreme_heat"])
        ]
        
        for temp, humidity, condition, expected_contains in combined_tests:
            result = WeatherTagGenerator.generate_all_tags(temp, humidity, condition)
            for expected_tag in expected_contains:
                assert expected_tag in result, f"Combined test failed: missing '{expected_tag}' in {result}"
            print(f"✅ Combined {temp}°C, {humidity}%, {condition} -> {result}")
        
        print("\n✅ All weather tag tests passed!")
        return True
        
    except ImportError as e:
        print(f"❌ Import error: {e}")
        return False
    except Exception as e:
        print(f"❌ Test failed: {e}")
        return False

def test_api_structure():
    """Test the API route structure."""
    try:
        from routes.weather_routes import router
        
        print("\n🧪 Testing API Route Structure...")
        
        # Get all route paths
        routes = [route.path for route in router.routes]
        expected_routes = [
            "/weather/get",
            "/weather/tags", 
            "/weather/bulk",
            "/weather/cache/cleanup",
            "/weather/health"
        ]
        
        for expected_route in expected_routes:
            assert expected_route in routes, f"Missing route: {expected_route}"
            print(f"✅ Route found: {expected_route}")
        
        print(f"\n✅ All {len(expected_routes)} API routes are properly defined!")
        return True
        
    except Exception as e:
        print(f"❌ API structure test failed: {e}")
        return False

def test_data_structures():
    """Test the data structure definitions."""
    try:
        from services.weather_service import WeatherLocation, WeatherData, WeatherResponse
        
        print("\n🧪 Testing Data Structures...")
        
        # Test WeatherLocation
        location = WeatherLocation(
            city="Kabirwala",
            country="PK", 
            coordinates={"lat": 31.42, "lon": 73.08}
        )
        print(f"✅ WeatherLocation: {location}")
        
        # Test WeatherData
        weather = WeatherData(
            temperature=25.5,
            feels_like=27.0,
            condition="Clear",
            description="clear sky",
            humidity=45
        )
        print(f"✅ WeatherData: {weather}")
        
        # Test WeatherResponse
        response = WeatherResponse(
            location=location,
            weather=weather,
            tags=["warm", "comfortable", "sunny"],
            timestamp="2025-11-19T18:30:00Z",
            cached=False
        )
        print(f"✅ WeatherResponse: {response}")
        
        print("\n✅ All data structures are properly defined!")
        return True
        
    except Exception as e:
        print(f"❌ Data structure test failed: {e}")
        return False

def main():
    """Run all tests."""
    print("🌤️  Weather Service Comprehensive Test Suite")
    print("=" * 50)
    
    tests = [
        ("Weather Tag Generation", test_weather_tags),
        ("API Route Structure", test_api_structure),
        ("Data Structures", test_data_structures)
    ]
    
    passed = 0
    total = len(tests)
    
    for test_name, test_func in tests:
        print(f"\n📋 Running {test_name}...")
        try:
            if test_func():
                passed += 1
        except Exception as e:
            print(f"❌ {test_name} failed with exception: {e}")
    
    print(f"\n🏁 Test Results: {passed}/{total} tests passed")
    
    if passed == total:
        print("🎉 All tests passed! Weather service is ready to use.")
        print("\nNext steps:")
        print("1. Get an OpenWeatherMap API key from https://openweathermap.org/api")
        print("2. Add your API key to .env file: OPENWEATHER_API_KEY=your-key-here")
        print("3. Start the server and test the endpoints")
        return True
    else:
        print("❌ Some tests failed. Please check the implementation.")
        return False

if __name__ == "__main__":
    success = main()
    sys.exit(0 if success else 1)

