"""
FastAPI Application

Main FastAPI application with profile management endpoints,
authentication middleware, and error handling.
"""

# Load environment variables FIRST, before any other imports
from dotenv import load_dotenv
load_dotenv()

import asyncio
from contextlib import asynccontextmanager
from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.exceptions import RequestValidationError
from pydantic import ValidationError
import uvicorn
from structlog import get_logger

from config import get_settings
from routes.profile_routes import router as profile_router
from routes.auth_routes import router as auth_router
from routes.food_image_routes import router as image_router
# from routes.weather_routes import router as weather_router
# Admin routes
from routes.admin_auth_routes import router as admin_auth_router
from routes.admin_food_routes import router as admin_food_router
from routes.admin_stats_routes import router as admin_stats_router
# Admin routes
from routes.admin_auth_routes import router as admin_auth_router
from routes.admin_food_routes import router as admin_food_router
from routes.admin_stats_routes import router as admin_stats_router
from utils.middleware import logging_middleware, error_logging_middleware
from utils.background_tasks import background_task_manager
from utils.exceptions import (
    ValidationError as CustomValidationError,
    NotFoundError, ConflictError, DatabaseError,
    WeatherServiceError, ExternalAPIError
)

logger = get_logger(__name__)
settings = get_settings()


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Application lifespan manager for startup and shutdown."""
    # Startup
    logger.info("Starting BIM Nutrition Backend API")
    
    # Initialize Firebase (already done in config)
    logger.info("Firebase initialized successfully")
    
    # Start background tasks
    await background_task_manager.start()
    
    yield
    
    # Shutdown
    logger.info("Shutting down BIM Nutrition Backend API")
    
    # Stop background tasks
    await background_task_manager.stop()


# Create FastAPI app
app = FastAPI(
    title="BIM Nutrition Backend",
    description="Complete Firebase-integrated backend for BIM nutrition tracking app with authentication system, profile management, weather integration, JWT tokens, email services, rate limiting, and comprehensive security features.",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
    lifespan=lifespan
)


# CORS Configuration
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins if isinstance(settings.cors_origins, list) else settings.cors_origins.split(",") if settings.cors_origins else ["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# Add custom middleware
app.middleware("http")(logging_middleware)
app.middleware("http")(error_logging_middleware)


# Custom exception handlers
@app.exception_handler(CustomValidationError)
async def validation_exception_handler(request: Request, exc: CustomValidationError):
    """Handle custom validation errors."""
    correlation_id = getattr(request.state, 'correlation_id', 'unknown')
    
    logger.warning(
        "Validation error",
        correlation_id=correlation_id,
        error=str(exc)
    )
    
    return JSONResponse(
        status_code=400,
        content={
            "status": "error",
            "message": str(exc),
            "error": {
                "type": "ValidationError",
                "correlation_id": correlation_id
            }
        },
        headers={"X-Correlation-ID": correlation_id}
    )


@app.exception_handler(RequestValidationError)
async def pydantic_validation_exception_handler(request: Request, exc: RequestValidationError):
    """Handle Pydantic validation errors."""
    correlation_id = getattr(request.state, 'correlation_id', 'unknown')
    
    logger.warning(
        "Request validation error",
        correlation_id=correlation_id,
        errors=exc.errors()
    )
    
    return JSONResponse(
        status_code=400,
        content={
            "status": "error", 
            "message": "Request validation failed",
            "error": {
                "type": "RequestValidationError",
                "details": exc.errors(),
                "correlation_id": correlation_id
            }
        },
        headers={"X-Correlation-ID": correlation_id}
    )


@app.exception_handler(NotFoundError)
async def not_found_exception_handler(request: Request, exc: NotFoundError):
    """Handle not found errors."""
    correlation_id = getattr(request.state, 'correlation_id', 'unknown')
    
    return JSONResponse(
        status_code=404,
        content={
            "status": "error",
            "message": str(exc),
            "error": {
                "type": "NotFoundError",
                "correlation_id": correlation_id
            }
        },
        headers={"X-Correlation-ID": correlation_id}
    )


@app.exception_handler(ConflictError)
async def conflict_exception_handler(request: Request, exc: ConflictError):
    """Handle conflict errors."""
    correlation_id = getattr(request.state, 'correlation_id', 'unknown')
    
    return JSONResponse(
        status_code=409,
        content={
            "status": "error",
            "message": str(exc),
            "error": {
                "type": "ConflictError",
                "correlation_id": correlation_id
            }
        },
        headers={"X-Correlation-ID": correlation_id}
    )


@app.exception_handler(DatabaseError)
async def database_exception_handler(request: Request, exc: DatabaseError):
    """Handle database errors."""
    correlation_id = getattr(request.state, 'correlation_id', 'unknown')
    
    logger.error(
        "Database error",
        correlation_id=correlation_id,
        error=str(exc)
    )
    
    return JSONResponse(
        status_code=500,
        content={
            "status": "error",
            "message": "Database operation failed",
            "error": {
                "type": "DatabaseError",
                "correlation_id": correlation_id
            }
        },
        headers={"X-Correlation-ID": correlation_id}
    )


@app.exception_handler(WeatherServiceError)
async def weather_exception_handler(request: Request, exc: WeatherServiceError):
    """Handle weather service errors."""
    correlation_id = getattr(request.state, 'correlation_id', 'unknown')
    
    logger.warning(
        "Weather service error",
        correlation_id=correlation_id,
        error=str(exc)
    )
    
    return JSONResponse(
        status_code=503,
        content={
            "status": "error",
            "message": "Weather service temporarily unavailable",
            "error": {
                "type": "WeatherServiceError",
                "details": str(exc),
                "correlation_id": correlation_id
            }
        },
        headers={"X-Correlation-ID": correlation_id}
    )


@app.exception_handler(ExternalAPIError)
async def external_api_exception_handler(request: Request, exc: ExternalAPIError):
    """Handle external API errors."""
    correlation_id = getattr(request.state, 'correlation_id', 'unknown')
    
    logger.warning(
        "External API error",
        correlation_id=correlation_id,
        error=str(exc)
    )
    
    return JSONResponse(
        status_code=502,
        content={
            "status": "error",
            "message": "External service error",
            "error": {
                "type": "ExternalAPIError",
                "details": str(exc),
                "correlation_id": correlation_id
            }
        },
        headers={"X-Correlation-ID": correlation_id}
    )


# Include routers
app.include_router(auth_router)
app.include_router(profile_router)
app.include_router(image_router)
# app.include_router(weather_router)

# Admin routers
app.include_router(admin_auth_router)
app.include_router(admin_food_router)
app.include_router(admin_stats_router)


# Root endpoints
@app.get("/")
async def root():
    """Root endpoint with API information."""
    return {
        "status": "success",
        "message": "BIM Nutrition Backend API",
        "version": "1.0.0",
        "docs": "/docs",
        "authentication": {
            "register": "POST /auth/register",
            "login": "POST /auth/login",
            "refresh": "POST /auth/refresh",
            "forgot_password": "POST /auth/forgot-password",
            "reset_password": "POST /auth/reset-password",
            "verify_email": "POST /auth/verify-email",
            "resend_verification": "POST /auth/resend-verification",
            "logout": "POST /auth/logout"
        },
        "profile": {
            "create": "POST /profile/create",
            "get": "GET /profile/me", 
            "update": "PUT /profile/update",
            "delete": "DELETE /profile/delete"
        }
    }


@app.get("/health")
async def health_check():
    """Health check endpoint."""
    return {
        "status": "healthy",
        "timestamp": asyncio.get_event_loop().time(),
        "environment": settings.environment
    }


# Run the application
if __name__ == "__main__":
    uvicorn.run(
        "backend.main:app",
        host=settings.api_host,
        port=settings.api_port,
        reload=settings.debug,
        log_level=settings.log_level.lower()
    )