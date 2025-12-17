"""
Weather Service

Comprehensive weather service that integrates with OpenWeatherMap API
and provides intelligent weather-based diet recommendations with caching.
"""

import asyncio
import hashlib
import math
from datetime import datetime, timedelta, timezone
from typing import Optional, Dict, Any, List, Union
from dataclasses import dataclass, asdict
import httpx
from structlog import get_logger

from config import get_settings
from utils.exceptions import WeatherServiceError, ExternalAPIError
from services.base_service import BaseService

logger = get_logger(__name__)
settings = get_settings()


@dataclass
class WeatherLocation:
    """Weather location data structure."""
    city: str
    country: str
    coordinates: Dict[str, float]  # {"lat": float, "lon": float}


@dataclass
class WeatherData:
    """Core weather data structure."""
    temperature: float
    feels_like: float
    condition: str
    description: str
    humidity: int


@dataclass
class WeatherResponse:
    """Complete weather response structure."""
    location: WeatherLocation
    weather: WeatherData
    tags: List[str]
    timestamp: str
    cached: bool


class WeatherTagGenerator:
    """Intelligent weather tag generation system."""
    
    @staticmethod
    def generate_temperature_tags(temp: float) -> List[str]:
        """Generate temperature-based tags."""
        tags = []
        
        if temp > 30:
            tags.append("hot")
        elif 20 <= temp <= 30:
            tags.append("warm")
        elif 15 <= temp < 20:
            tags.append("moderate")
        elif 5 <= temp < 15:
            tags.append("cool")
        else:  # temp < 5
            tags.append("cold")
        
        return tags
    
    @staticmethod
    def generate_humidity_tags(humidity: int) -> List[str]:
        """Generate humidity-based tags."""
        tags = []
        
        if humidity > 70:
            tags.append("humid")
        elif humidity < 30:
            tags.append("dry")
        else:  # 30-70%
            tags.append("comfortable")
        
        return tags
    
    @staticmethod
    def generate_condition_tags(condition: str) -> List[str]:
        """Generate weather condition tags."""
        condition_lower = condition.lower()
        tags = []
        
        if "clear" in condition_lower:
            tags.append("sunny")
        elif "cloud" in condition_lower:
            tags.append("cloudy")
        elif "rain" in condition_lower:
            tags.append("rainy")
        elif "drizzle" in condition_lower:
            tags.append("light_rain")
        elif "snow" in condition_lower:
            tags.append("snowy")
        elif "thunderstorm" in condition_lower:
            tags.append("stormy")
        elif "mist" in condition_lower or "fog" in condition_lower:
            tags.append("foggy")
        
        return tags
    
    @staticmethod
    def generate_combined_tags(temp: float, humidity: int, condition: str) -> List[str]:
        """Generate combined tags for specialized recommendations."""
        combined_tags = []
        
        # Hot and humid combination
        if temp > 25 and humidity > 70:
            combined_tags.append("hot_humid")
        
        # Cold and dry combination
        if temp < 10 and humidity < 40:
            combined_tags.append("cold_dry")
        
        # Rainy weather (any rain condition)
        if "rain" in condition.lower() or "drizzle" in condition.lower():
            combined_tags.append("rainy")
        
        # Perfect weather
        if 20 <= temp <= 26 and 40 <= humidity <= 60 and "clear" in condition.lower():
            combined_tags.append("perfect")
        
        # Extreme weather combinations
        if temp > 35:
            combined_tags.append("extreme_heat")
        if temp < 0:
            combined_tags.append("extreme_cold")
        if humidity > 85:
            combined_tags.append("very_humid")
        
        return combined_tags
    
    @classmethod
    def generate_all_tags(cls, temp: float, humidity: int, condition: str) -> List[str]:
        """Generate all weather tags."""
        tags = []
        
        # Basic tags
        tags.extend(cls.generate_temperature_tags(temp))
        tags.extend(cls.generate_humidity_tags(humidity))
        tags.extend(cls.generate_condition_tags(condition))
        
        # Combined tags for special conditions
        tags.extend(cls.generate_combined_tags(temp, humidity, condition))
        
        # Remove duplicates while preserving order
        return list(dict.fromkeys(tags))


class RateLimiter:
    """Simple in-memory rate limiter for API calls."""
    
    def __init__(self, max_calls_per_minute: int = 50):
        self.max_calls = max_calls_per_minute
        self.calls = []
    
    def can_make_request(self) -> bool:
        """Check if we can make an API request without hitting rate limits."""
        now = datetime.now()
        # Remove calls older than 1 minute
        self.calls = [call_time for call_time in self.calls if now - call_time < timedelta(minutes=1)]
        
        return len(self.calls) < self.max_calls
    
    def record_request(self):
        """Record that an API request was made."""
        self.calls.append(datetime.now())


class WeatherService(BaseService):
    """Comprehensive weather service with intelligent tagging and caching."""
    
    def __init__(self):
        super().__init__()
        self.api_key = getattr(settings, 'openweather_api_key', None)
        self.base_url = "https://api.openweathermap.org/data/2.5/weather"
        self.cache_collection = "weather_cache"
        self.cache_duration = getattr(settings, 'weather_cache_duration', 3600)  # seconds
        self.stale_duration = getattr(settings, 'weather_cache_stale_duration', 86400)  # 24 hours
        self.rate_limiter = RateLimiter(max_calls_per_minute=50)
        self.timeout = 10
    
    def get_collection_name(self) -> str:
        """Return the Firestore collection name."""
        return "weather_cache"
    
    def get_model_class(self):
        """Return the Pydantic model class."""
        # WeatherService doesn't use a standard model
        return None
        
        if not self.api_key:
            logger.error("openweather_api_key_missing")
            raise ValueError("OpenWeatherMap API key is required")
    
    def _generate_cache_key(self, lat: float, lon: float) -> str:
        """Generate cache key from coordinates (rounded to 2 decimal places)."""
        rounded_lat = round(lat, 2)
        rounded_lon = round(lon, 2)
        return f"{rounded_lat}_{rounded_lon}"
    
    async def get_cached_weather(self, lat: float, lon: float) -> Optional[Dict]:
        """Retrieve cached weather data if valid."""
        cache_key = self._generate_cache_key(lat, lon)
        
        try:
            doc_ref = self.db.collection(self.cache_collection).document(cache_key)
            doc = await self._run_async_operation(doc_ref.get)
            
            if not doc.exists:
                logger.info("cache_miss", cache_key=cache_key)
                return None
            
            cache_data = doc.to_dict()
            expires_at = cache_data.get("expires_at")
            
            if expires_at and expires_at > datetime.now(timezone.utc):
                logger.info("cache_hit", cache_key=cache_key)
                return cache_data
            else:
                logger.info("cache_expired", cache_key=cache_key, expires_at=expires_at)
                return None
                
        except Exception as e:
            logger.error("cache_retrieval_failed", error=str(e), cache_key=cache_key)
            return None
    
    async def get_stale_cache(self, lat: float, lon: float) -> Optional[Dict]:
        """Get stale cache data as fallback when API fails."""
        cache_key = self._generate_cache_key(lat, lon)
        
        try:
            doc_ref = self.db.collection(self.cache_collection).document(cache_key)
            doc = await self._run_async_operation(doc_ref.get)
            
            if not doc.exists:
                return None
            
            cache_data = doc.to_dict()
            cached_at = cache_data.get("cached_at")
            
            # Check if cache is not older than stale duration
            if cached_at:
                stale_limit = datetime.now(timezone.utc) - timedelta(seconds=self.stale_duration)
                if cached_at > stale_limit:
                    logger.info("stale_cache_used", cache_key=cache_key, cached_at=cached_at)
                    return cache_data
            
            return None
            
        except Exception as e:
            logger.error("stale_cache_retrieval_failed", error=str(e), cache_key=cache_key)
            return None
    
    async def cache_weather_data(self, lat: float, lon: float, weather_data: Dict) -> bool:
        """Cache weather data in Firestore."""
        cache_key = self._generate_cache_key(lat, lon)
        now = datetime.now(timezone.utc)
        
        cache_entry = {
            "location_key": cache_key,
            "city": weather_data["location"]["city"],
            "country": weather_data["location"]["country"],
            "temperature": weather_data["weather"]["temperature"],
            "feels_like": weather_data["weather"]["feels_like"],
            "condition": weather_data["weather"]["condition"],
            "description": weather_data["weather"]["description"],
            "humidity": weather_data["weather"]["humidity"],
            "weather_tags": weather_data["tags"],
            "cached_at": now,
            "expires_at": now + timedelta(seconds=self.cache_duration),
            "coordinates": weather_data["location"]["coordinates"],
            "raw_data": weather_data.get("raw_data", {})
        }
        
        try:
            doc_ref = self.db.collection(self.cache_collection).document(cache_key)
            await self._run_async_operation(doc_ref.set, cache_entry)
            logger.info("weather_cached", cache_key=cache_key, expires_at=cache_entry["expires_at"])
            return True
            
        except Exception as e:
            logger.error("cache_storage_failed", error=str(e), cache_key=cache_key)
            return False
    
    async def get_weather_by_coordinates(
        self, 
        latitude: float, 
        longitude: float, 
        force_refresh: bool = False
    ) -> WeatherResponse:
        """Get weather data by coordinates with intelligent caching."""
        
        # Validate coordinates
        if not (-90 <= latitude <= 90) or not (-180 <= longitude <= 180):
            raise ValueError("Invalid coordinates: latitude must be -90 to 90, longitude -180 to 180")
        
        # Check cache first (unless force refresh)
        if not force_refresh:
            cached_data = await self.get_cached_weather(latitude, longitude)
            if cached_data:
                return self._build_response_from_cache(cached_data, cached=True)
        
        # Check rate limit before making API call
        if not self.rate_limiter.can_make_request():
            logger.warning("rate_limit_reached", lat=latitude, lon=longitude)
            # Try to use stale cache as fallback
            stale_data = await self.get_stale_cache(latitude, longitude)
            if stale_data:
                logger.info("using_stale_cache_due_to_rate_limit")
                return self._build_response_from_cache(stale_data, cached=True)
            else:
                raise WeatherServiceError("Rate limit exceeded and no cached data available")
        
        # Make API call
        try:
            weather_data = await self._fetch_weather_from_api(latitude=latitude, longitude=longitude)
            
            # Cache the fresh data
            await self.cache_weather_data(latitude, longitude, weather_data)
            
            return WeatherResponse(**weather_data, cached=False)
            
        except Exception as api_error:
            logger.error("api_call_failed", error=str(api_error), lat=latitude, lon=longitude)
            
            # Try to use stale cache as fallback
            stale_data = await self.get_stale_cache(latitude, longitude)
            if stale_data:
                logger.info("using_stale_cache_due_to_api_failure")
                return self._build_response_from_cache(stale_data, cached=True)
            else:
                raise WeatherServiceError(f"Weather data unavailable: {str(api_error)}")
    
    async def get_weather_by_city(self, city: str, force_refresh: bool = False) -> WeatherResponse:
        """Get weather data by city name."""
        if not city or len(city.strip()) < 2:
            raise ValueError("City name must be at least 2 characters long")
        
        # For city-based requests, we need to get coordinates first from API
        try:
            weather_data = await self._fetch_weather_from_api(city=city.strip())
            
            # Extract coordinates for caching
            coordinates = weather_data["location"]["coordinates"]
            lat, lon = coordinates["lat"], coordinates["lon"]
            
            # Cache the data using coordinates
            await self.cache_weather_data(lat, lon, weather_data)
            
            return WeatherResponse(**weather_data, cached=False)
            
        except Exception as api_error:
            logger.error("city_weather_fetch_failed", error=str(api_error), city=city)
            raise WeatherServiceError(f"Weather data unavailable for {city}: {str(api_error)}")
    
    async def get_weather_tags_only(self, latitude: float, longitude: float) -> List[str]:
        """Get only weather tags for faster diet recommendation processing."""
        weather_response = await self.get_weather_by_coordinates(latitude, longitude)
        return weather_response.tags
    
    async def get_bulk_weather(self, locations: List[Dict[str, float]]) -> List[WeatherResponse]:
        """Fetch weather for multiple locations concurrently."""
        tasks = []
        
        for location in locations:
            if "lat" in location and "lon" in location:
                task = self.get_weather_by_coordinates(location["lat"], location["lon"])
                tasks.append(task)
        
        if not tasks:
            return []
        
        # Execute all requests concurrently
        results = await asyncio.gather(*tasks, return_exceptions=True)
        
        # Filter out exceptions and return successful responses
        weather_responses = []
        for result in results:
            if isinstance(result, WeatherResponse):
                weather_responses.append(result)
            else:
                logger.error("bulk_weather_request_failed", error=str(result))
        
        return weather_responses
    
    async def _fetch_weather_from_api(
        self, 
        latitude: Optional[float] = None, 
        longitude: Optional[float] = None,
        city: Optional[str] = None
    ) -> Dict:
        """Fetch weather data from OpenWeatherMap API."""
        
        # Build query parameters
        params = {
            "appid": self.api_key,
            "units": "metric"  # Get Celsius directly
        }
        
        if latitude is not None and longitude is not None:
            params["lat"] = latitude
            params["lon"] = longitude
        elif city:
            params["q"] = city
        else:
            raise ValueError("Either coordinates or city name must be provided")
        
        # Record the API request for rate limiting
        self.rate_limiter.record_request()
        
        async with httpx.AsyncClient(timeout=self.timeout) as client:
            try:
                response = await client.get(self.base_url, params=params)
                
                if response.status_code == 401:
                    raise ExternalAPIError("Invalid API key")
                elif response.status_code == 404:
                    raise ExternalAPIError("Location not found")
                elif response.status_code == 429:
                    raise ExternalAPIError("Rate limit exceeded")
                elif response.status_code >= 500:
                    raise ExternalAPIError("Weather service temporarily unavailable")
                
                response.raise_for_status()
                api_data = response.json()
                
                return self._parse_api_response(api_data)
                
            except httpx.TimeoutException:
                raise ExternalAPIError("Weather service timeout")
            except httpx.RequestError as e:
                raise ExternalAPIError(f"Network error: {str(e)}")
    
    def _parse_api_response(self, api_data: Dict) -> Dict:
        """Parse OpenWeatherMap API response into our data structure."""
        
        # Extract basic weather data
        main_data = api_data["main"]
        weather_data = api_data["weather"][0]
        sys_data = api_data.get("sys", {})
        
        temperature = main_data["temp"]
        feels_like = main_data["feels_like"]
        humidity = main_data["humidity"]
        condition = weather_data["main"]
        description = weather_data["description"]
        
        # Generate weather tags
        tags = WeatherTagGenerator.generate_all_tags(temperature, humidity, condition)
        
        # Build location data
        location = WeatherLocation(
            city=api_data["name"],
            country=sys_data.get("country", ""),
            coordinates={
                "lat": api_data["coord"]["lat"],
                "lon": api_data["coord"]["lon"]
            }
        )
        
        # Build weather data
        weather = WeatherData(
            temperature=temperature,
            feels_like=feels_like,
            condition=condition,
            description=description,
            humidity=humidity
        )
        
        return {
            "location": asdict(location),
            "weather": asdict(weather),
            "tags": tags,
            "timestamp": datetime.now(timezone.utc).isoformat(),
            "raw_data": api_data  # Store full response for reference
        }
    
    def _build_response_from_cache(self, cache_data: Dict, cached: bool) -> WeatherResponse:
        """Build WeatherResponse from cached data."""
        
        location = WeatherLocation(
            city=cache_data["city"],
            country=cache_data["country"],
            coordinates=cache_data["coordinates"]
        )
        
        weather = WeatherData(
            temperature=cache_data["temperature"],
            feels_like=cache_data["feels_like"],
            condition=cache_data["condition"],
            description=cache_data["description"],
            humidity=cache_data["humidity"]
        )
        
        return WeatherResponse(
            location=location,
            weather=weather,
            tags=cache_data["weather_tags"],
            timestamp=cache_data["cached_at"].isoformat(),
            cached=cached
        )
    
    
    async def cleanup_expired_cache(self) -> int:
        """Clean up expired weather cache entries."""
        try:
            cutoff_time = datetime.now(timezone.utc) - timedelta(seconds=self.stale_duration)
            
            # Query expired entries
            collection_ref = self.db.collection(self.cache_collection)
            expired_query = collection_ref.where("cached_at", "<", cutoff_time)
            expired_docs = expired_query.stream()
            
            deleted_count = 0
            batch = self.db.batch()
            
            for doc in expired_docs:
                batch.delete(doc.reference)
                deleted_count += 1
                
                # Commit in batches of 500 (Firestore limit)
                if deleted_count % 500 == 0:
                    await self._run_async_operation(batch.commit)
                    batch = self.db.batch()
            
            # Commit remaining deletes
            if deleted_count % 500 != 0:
                await self._run_async_operation(batch.commit)
            
            logger.info("cache_cleanup_completed", deleted_count=deleted_count)
            return deleted_count
            
        except Exception as e:
            logger.error("cache_cleanup_failed", error=str(e))
            return 0
    
    # Legacy compatibility methods
    async def get_weather_by_location(
        self, 
        latitude: float, 
        longitude: float,
        force_refresh: bool = False
    ) -> Dict[str, Any]:
        """Legacy method - use get_weather_by_coordinates instead."""
        response = await self.get_weather_by_coordinates(latitude, longitude, force_refresh)
        
        # Convert to legacy format
        return {
            'temperature': response.weather.temperature,
            'condition': response.weather.condition,
            'humidity': response.weather.humidity,
            'description': response.weather.description,
            'location_key': self._generate_cache_key(latitude, longitude),
            'latitude': latitude,
            'longitude': longitude,
            'cached_at': datetime.fromisoformat(response.timestamp.replace('Z', '+00:00')),
            'expires_at': datetime.fromisoformat(response.timestamp.replace('Z', '+00:00')) + timedelta(seconds=self.cache_duration),
            'weather_tags': response.tags,
            'cached': response.cached
        }


# Global service instance - will be imported from services.__init__.py
# weather_service = WeatherService()  # Commented out to prevent duplicate instance