"""
Simplified Weather Routes (no problematic model dependencies)
"""

from typing import List, Optional
from fastapi import APIRouter, HTTPException, Query, BackgroundTasks
from pydantic import BaseModel, Field
from structlog import get_logger
import httpx
import os
from dotenv import load_dotenv

load_dotenv()

logger = get_logger(__name__)

router = APIRouter(prefix="/weather", tags=["weather"])


class LocationRequest(BaseModel):
    """Location coordinates request model."""
    lat: float = Field(..., ge=-90, le=90, description="Latitude (-90 to 90)")
    lon: float = Field(..., ge=-180, le=180, description="Longitude (-180 to 180)")


class WeatherResponse(BaseModel):
    """Weather data response model."""
    temperature: float
    description: str
    humidity: int
    pressure: float
    feels_like: float
    wind_speed: float
    location: str


@router.get("/current", response_model=WeatherResponse)
async def get_current_weather(
    lat: float = Query(..., ge=-90, le=90, description="Latitude"),
    lon: float = Query(..., ge=-180, le=180, description="Longitude")
):
    """
    Get current weather for specified coordinates using OpenWeatherMap API.
    
    Args:
        lat: Latitude (-90 to 90)
        lon: Longitude (-180 to 180)
        
    Returns:
        Current weather data including temperature, description, and other metrics.
    """
    api_key = os.getenv("OPENWEATHER_API_KEY")
    if not api_key:
        raise HTTPException(status_code=500, detail="Weather API key not configured")
    
    url = f"https://api.openweathermap.org/data/2.5/weather"
    params = {
        "lat": lat,
        "lon": lon,
        "appid": api_key,
        "units": "metric"
    }
    
    try:
        async with httpx.AsyncClient() as client:
            response = await client.get(url, params=params)
            response.raise_for_status()
            data = response.json()
            
        return WeatherResponse(
            temperature=data["main"]["temp"],
            description=data["weather"][0]["description"],
            humidity=data["main"]["humidity"],
            pressure=data["main"]["pressure"],
            feels_like=data["main"]["feels_like"],
            wind_speed=data["wind"]["speed"],
            location=f"{data['name']}, {data['sys']['country']}"
        )
        
    except httpx.HTTPStatusError as e:
        logger.error("OpenWeatherMap API error", status_code=e.response.status_code)
        raise HTTPException(status_code=502, detail="Weather service unavailable")
    except httpx.RequestError as e:
        logger.error("Weather API request failed", error=str(e))
        raise HTTPException(status_code=503, detail="Unable to connect to weather service")
    except KeyError as e:
        logger.error("Unexpected weather API response format", missing_key=str(e))
        raise HTTPException(status_code=502, detail="Invalid weather data received")


@router.get("/health")
async def weather_health():
    """Health check for weather service."""
    api_key = os.getenv("OPENWEATHER_API_KEY")
    return {
        "status": "ok",
        "service": "weather",
        "api_configured": bool(api_key)
    }