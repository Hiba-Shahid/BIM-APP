"""
Profile Management API Routes

FastAPI endpoints for user profile management including creation,
retrieval, and updates with weather integration.
"""

from typing import Dict, Any
from fastapi import APIRouter, Depends, HTTPException, status, Request
from structlog import get_logger

from models.profile_requests import (
    ProfileCreateRequest, ProfileUpdateRequest, ProfileResponse,
    APIResponse, ErrorResponse
)
from services.profile_service import profile_service
from utils.auth import get_current_user_id
from utils.exceptions import (
    ValidationError, NotFoundError, ConflictError, DatabaseError
)

logger = get_logger(__name__)
router = APIRouter(prefix="/profile", tags=["Profile Management"])


def create_success_response(data: Any, message: str) -> Dict[str, Any]:
    """Create standardized success response."""
    return {
        "status": "success",
        "message": message,
        "data": data
    }


def create_error_response(error_type: str, message: str, details: Any = None) -> Dict[str, Any]:
    """Create standardized error response."""
    error_data = {
        "type": error_type,
        "details": details
    }
    return {
        "status": "error",
        "message": message,
        "error": error_data
    }


@router.post(
    "/create",
    response_model=APIResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Create User Profile",
    description="Create a new user profile with personal information, goals, and location data. Automatically fetches and caches weather data based on location."
)
async def create_profile(
    profile_data: ProfileCreateRequest,
    user_id: str = Depends(get_current_user_id),
    request: Request = None
) -> Dict[str, Any]:
    """
    Create new user profile in Firestore profiles collection.
    
    - **Height**: Must be between 50-300 cm
    - **Weight**: Must be between 20-500 kg  
    - **Diet Type**: One of: vegetarian, vegan, non-vegetarian, keto, paleo, mediterranean
    - **Goals**: Array of health/fitness goals
    - **Active Hours**: Daily active time range in HH:MM format
    - **Location**: Coordinates for weather data fetching
    
    Returns profile data with calculated BMI and current weather information.
    """
    correlation_id = getattr(request.state, 'correlation_id', 'unknown') if request else 'unknown'
    
    try:
        logger.info(
            "Creating user profile",
            user_id=user_id,
            correlation_id=correlation_id,
            diet_type=profile_data.diet_type.value,
            goals=len(profile_data.user_goals),
            location_city=profile_data.location.city
        )
        
        # Create profile using service
        created_profile = await profile_service.create_user_profile(user_id, profile_data)
        
        logger.info(
            "Successfully created profile",
            user_id=user_id,
            correlation_id=correlation_id,
            profile_id=created_profile['profile_id'],
            bmi=created_profile.get('bmi')
        )
        
        return create_success_response(
            data=created_profile,
            message="Profile created successfully"
        )
        
    except ConflictError as e:
        logger.warning(
            "Profile creation conflict",
            user_id=user_id,
            correlation_id=correlation_id,
            error=str(e)
        )
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=create_error_response("ConflictError", str(e))
        )
        
    except ValidationError as e:
        logger.warning(
            "Profile validation error",
            user_id=user_id,
            correlation_id=correlation_id,
            error=str(e)
        )
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=create_error_response("ValidationError", str(e))
        )
        
    except Exception as e:
        logger.error(
            "Error creating profile",
            user_id=user_id,
            correlation_id=correlation_id,
            error=str(e),
            error_type=type(e).__name__
        )
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=create_error_response(
                "InternalServerError", 
                "Failed to create profile",
                {"correlation_id": correlation_id}
            )
        )


@router.get(
    "/me",
    response_model=APIResponse,
    summary="Get User Profile",
    description="Retrieve authenticated user's profile with current weather data. Weather cache is refreshed if older than 1 hour."
)
async def get_my_profile(
    user_id: str = Depends(get_current_user_id),
    request: Request = None
) -> Dict[str, Any]:
    """
    Retrieve authenticated user's profile.
    
    - Extracts user ID from Firebase Auth token
    - Fetches profile from Firestore
    - Includes current weather data (refreshed if stale)
    - Returns profile with calculated fields (BMI, age, etc.)
    """
    correlation_id = getattr(request.state, 'correlation_id', 'unknown') if request else 'unknown'
    
    try:
        logger.info(
            "Retrieving user profile",
            user_id=user_id,
            correlation_id=correlation_id
        )
        
        # Get profile using service
        profile = await profile_service.get_user_profile(user_id, include_weather=True)
        
        logger.info(
            "Successfully retrieved profile",
            user_id=user_id,
            correlation_id=correlation_id,
            has_weather=profile.get('current_weather') is not None
        )
        
        return create_success_response(
            data=profile,
            message="Profile retrieved successfully"
        )
        
    except NotFoundError as e:
        logger.warning(
            "Profile not found",
            user_id=user_id,
            correlation_id=correlation_id
        )
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=create_error_response("NotFoundError", str(e))
        )
        
    except Exception as e:
        logger.error(
            "Error retrieving profile",
            user_id=user_id,
            correlation_id=correlation_id,
            error=str(e),
            error_type=type(e).__name__
        )
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=create_error_response(
                "InternalServerError",
                "Failed to retrieve profile",
                {"correlation_id": correlation_id}
            )
        )


@router.put(
    "/update",
    response_model=APIResponse,
    summary="Update User Profile", 
    description="Update existing user profile. Only provided fields will be updated. Location changes trigger weather data refresh."
)
async def update_profile(
    updates: ProfileUpdateRequest,
    user_id: str = Depends(get_current_user_id),
    request: Request = None
) -> Dict[str, Any]:
    """
    Update existing user profile.
    
    - **All fields are optional** - only provided fields will be updated
    - **BMI recalculated** if height or weight changes
    - **Weather data refreshed** if location changes
    - **Data integrity maintained** for unchanged fields
    
    At least one field must be provided for the update.
    """
    correlation_id = getattr(request.state, 'correlation_id', 'unknown') if request else 'unknown'
    
    try:
        # Get list of fields being updated
        update_fields = [k for k, v in updates.dict().items() if v is not None]
        
        logger.info(
            "Updating user profile",
            user_id=user_id,
            correlation_id=correlation_id,
            update_fields=update_fields
        )
        
        # Update profile using service
        updated_profile = await profile_service.update_user_profile(user_id, updates)
        
        logger.info(
            "Successfully updated profile",
            user_id=user_id,
            correlation_id=correlation_id,
            updated_fields=update_fields
        )
        
        return create_success_response(
            data=updated_profile,
            message="Profile updated successfully"
        )
        
    except NotFoundError as e:
        logger.warning(
            "Profile not found for update",
            user_id=user_id,
            correlation_id=correlation_id
        )
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=create_error_response("NotFoundError", str(e))
        )
        
    except ValidationError as e:
        logger.warning(
            "Profile update validation error",
            user_id=user_id,
            correlation_id=correlation_id,
            error=str(e)
        )
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=create_error_response("ValidationError", str(e))
        )
        
    except Exception as e:
        logger.error(
            "Error updating profile",
            user_id=user_id,
            correlation_id=correlation_id,
            error=str(e),
            error_type=type(e).__name__
        )
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=create_error_response(
                "InternalServerError",
                "Failed to update profile", 
                {"correlation_id": correlation_id}
            )
        )


@router.delete(
    "/delete",
    response_model=APIResponse,
    summary="Delete User Profile",
    description="Delete the authenticated user's profile permanently."
)
async def delete_profile(
    user_id: str = Depends(get_current_user_id),
    request: Request = None
) -> Dict[str, Any]:
    """
    Delete authenticated user's profile.
    
    This is a permanent action that cannot be undone.
    """
    correlation_id = getattr(request.state, 'correlation_id', 'unknown') if request else 'unknown'
    
    try:
        logger.info(
            "Deleting user profile",
            user_id=user_id,
            correlation_id=correlation_id
        )
        
        # Delete profile using service
        await profile_service.delete_user_profile(user_id)
        
        logger.info(
            "Successfully deleted profile",
            user_id=user_id,
            correlation_id=correlation_id
        )
        
        return create_success_response(
            data={"user_id": user_id},
            message="Profile deleted successfully"
        )
        
    except NotFoundError as e:
        logger.warning(
            "Profile not found for deletion",
            user_id=user_id,
            correlation_id=correlation_id
        )
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=create_error_response("NotFoundError", str(e))
        )
        
    except Exception as e:
        logger.error(
            "Error deleting profile",
            user_id=user_id,
            correlation_id=correlation_id,
            error=str(e),
            error_type=type(e).__name__
        )
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=create_error_response(
                "InternalServerError",
                "Failed to delete profile",
                {"correlation_id": correlation_id}
            )
        )