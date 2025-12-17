"""
Food Image API Routes

Endpoints for AI-powered food image recognition and management.
"""

import uuid
from datetime import datetime
from typing import Optional, List
from fastapi import APIRouter, HTTPException, UploadFile, File, Form, Query, Depends, BackgroundTasks
from fastapi.responses import JSONResponse
from structlog import get_logger

from models.food_image_model import (
    FoodImageModel,
    FoodImageUploadResponse,
    FoodImageAnalysisResponse,
    FoodCorrectionRequest,
    ImageStatus,
    MealType
)
# Firebase import removed get_storage_service
from services.food_analysis_service import get_analysis_service
# Database access now handled directly via Supabase client
# from config import get_db  # Firebase removed

logger = get_logger(__name__)
router = APIRouter(prefix="/api/v1/image", tags=["food-image"])


# Dependency to get current user (simplified - replace with actual auth)
async def get_current_user_id() -> str:
    """Get current user ID from authentication token."""
    # TODO: Implement actual JWT token validation
    # For now, return a placeholder
    return "user_test_123"


@router.post("/upload", response_model=FoodImageUploadResponse)
async def upload_food_image(
    background_tasks: BackgroundTasks,
    image: UploadFile = File(..., description="Food image file"),
    meal_type: Optional[MealType] = Form(None, description="Type of meal"),
    meal_timestamp: Optional[str] = Form(None, description="Meal timestamp (ISO format)"),
    user_id: str = Depends(get_current_user_id)
):
    """
    Upload a food image for analysis.
    
    Process:
    1. Validate and upload image to Firebase Storage
    2. Create database entry
    3. Trigger ML analysis in background
    4. Return image ID and upload URL
    
    Args:
        image: Image file (JPG, JPEG, PNG, max 10MB)
        meal_type: Type of meal (breakfast/lunch/dinner/snack)
        meal_timestamp: When the meal was consumed
        user_id: Current user ID (from auth token)
        
    Returns:
        Upload response with image ID and status
    """
    try:
        logger.info("Food image upload started", user_id=user_id, filename=image.filename)
        
        # Read image content
        image_content = await image.read()
        
        # Get storage service
        storage_service = get_storage_service()
        
        # Upload to Firebase Storage
        original_url, processed_url, thumbnail_url, metadata = await storage_service.upload_image(
            file_content=image_content,
            filename=image.filename,
            user_id=user_id,
            content_type=image.content_type
        )
        
        # Generate image ID
        image_id = f"img_{uuid.uuid4().hex[:12]}"
        
        # Parse meal timestamp
        meal_timestamp_dt = None
        if meal_timestamp:
            try:
                meal_timestamp_dt = datetime.fromisoformat(meal_timestamp.replace('Z', '+00:00'))
            except Exception:
                pass
        
        # Create database entry
        db = get_db()
        food_image = FoodImageModel(
            image_id=image_id,
            user_id=user_id,
            storage_path=metadata["processed_path"],
            public_url=processed_url,
            thumbnail_url=thumbnail_url,
            uploaded_at=datetime.utcnow(),
            file_size=metadata["file_size"],
            file_format=metadata["format"],
            dimensions=metadata["dimensions"],
            status=ImageStatus.UPLOADED,
            meal_type=meal_type,
            meal_timestamp=meal_timestamp_dt
        )
        
        # Save to Firestore
        db.collection("food_images").document(image_id).set(food_image.dict())
        
        # Trigger ML analysis in background
        analysis_service = get_analysis_service()
        background_tasks.add_task(
            analysis_service.analyze_food_image,
            image_id=image_id,
            image_url=processed_url,
            user_id=user_id
        )
        
        logger.info(
            "Food image uploaded successfully",
            image_id=image_id,
            user_id=user_id,
            file_size=metadata["file_size"]
        )
        
        return FoodImageUploadResponse(
            image_id=image_id,
            upload_url=processed_url,
            thumbnail_url=thumbnail_url,
            analysis_status=ImageStatus.ANALYZING,
            estimated_time="2-5 seconds"
        )
        
    except ValueError as e:
        logger.error("Image validation failed", error=str(e))
        raise HTTPException(status_code=400, detail=str(e))
    except Exception as e:
        logger.error("Image upload failed", error=str(e), user_id=user_id)
        raise HTTPException(status_code=500, detail=f"Upload failed: {str(e)}")


@router.get("/analyze/{image_id}", response_model=FoodImageAnalysisResponse)
async def get_image_analysis(
    image_id: str,
    user_id: str = Depends(get_current_user_id)
):
    """
    Get food image analysis results.
    
    Returns current analysis status and results if available.
    
    Args:
        image_id: Image identifier
        user_id: Current user ID (from auth token)
        
    Returns:
        Analysis results including detected food and nutrition
    """
    try:
        logger.info("Fetching image analysis", image_id=image_id, user_id=user_id)
        
        # Get analysis service
        analysis_service = get_analysis_service()
        analysis_data = await analysis_service.get_analysis_status(image_id)
        
        if not analysis_data:
            raise HTTPException(status_code=404, detail="Image not found")
        
        # Build response
        detected_food = None
        if analysis_data.get("ml_analysis"):
            ml_analysis = analysis_data["ml_analysis"]
            detected_food = {
                "name": ml_analysis.get("primary_food"),
                "confidence": ml_analysis.get("confidence_score", 0.0),
                "alternatives": [
                    food["name"] for food in ml_analysis.get("detected_foods", [])[1:4]
                ]
            }
        
        nutrition = None
        if analysis_data.get("nutrition_data"):
            nutrition = analysis_data["nutrition_data"]
        
        status = ImageStatus(analysis_data.get("status", ImageStatus.UPLOADED))
        
        return FoodImageAnalysisResponse(
            image_id=image_id,
            detected_food=detected_food,
            nutrition=nutrition,
            can_correct=True,
            analyzed_at=analysis_data.get("analyzed_at"),
            status=status,
            error_message=analysis_data.get("error_message")
        )
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error("Failed to fetch analysis", image_id=image_id, error=str(e))
        raise HTTPException(status_code=500, detail=f"Failed to fetch analysis: {str(e)}")


@router.post("/correct/{image_id}")
async def correct_food_identification(
    image_id: str,
    correction: FoodCorrectionRequest,
    user_id: str = Depends(get_current_user_id)
):
    """
    Correct food identification and re-fetch nutrition data.
    
    User-provided corrections help improve ML model accuracy.
    
    Args:
        image_id: Image identifier
        correction: Corrected food name
        user_id: Current user ID (from auth token)
        
    Returns:
        Updated analysis with new nutrition data
    """
    try:
        logger.info(
            "Food correction submitted",
            image_id=image_id,
            corrected_food=correction.correct_food_name,
            user_id=user_id
        )
        
        # Get analysis service
        analysis_service = get_analysis_service()
        
        # Reanalyze with correction
        result = await analysis_service.reanalyze_with_correction(
            image_id=image_id,
            corrected_food_name=correction.correct_food_name,
            user_id=user_id
        )
        
        if not result["success"]:
            raise HTTPException(status_code=400, detail=result.get("error", "Correction failed"))
        
        logger.info("Food correction processed successfully", image_id=image_id)
        
        return {
            "status": "success",
            "message": "Food identification corrected successfully",
            "data": result
        }
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error("Food correction failed", image_id=image_id, error=str(e))
        raise HTTPException(status_code=500, detail=f"Correction failed: {str(e)}")


@router.get("/history")
async def get_image_history(
    limit: int = Query(20, ge=1, le=100, description="Number of images to return"),
    offset: int = Query(0, ge=0, description="Pagination offset"),
    meal_type: Optional[MealType] = Query(None, description="Filter by meal type"),
    start_date: Optional[str] = Query(None, description="Start date (ISO format)"),
    end_date: Optional[str] = Query(None, description="End date (ISO format)"),
    user_id: str = Depends(get_current_user_id)
):
    """
    Get user's food image history.
    
    Returns list of uploaded images with analysis results.
    
    Args:
        limit: Maximum number of images to return
        offset: Pagination offset
        meal_type: Filter by meal type
        start_date: Filter images from this date
        end_date: Filter images until this date
        user_id: Current user ID (from auth token)
        
    Returns:
        List of food images with metadata
    """
    try:
        logger.info("Fetching image history", user_id=user_id, limit=limit, offset=offset)
        
        db = get_db()
        query = db.collection("food_images").where("user_id", "==", user_id)
        
        # Apply filters
        if meal_type:
            query = query.where("meal_type", "==", meal_type.value)
        
        if start_date:
            try:
                start_dt = datetime.fromisoformat(start_date.replace('Z', '+00:00'))
                query = query.where("uploaded_at", ">=", start_dt)
            except Exception:
                pass
        
        if end_date:
            try:
                end_dt = datetime.fromisoformat(end_date.replace('Z', '+00:00'))
                query = query.where("uploaded_at", "<=", end_dt)
            except Exception:
                pass
        
        # Order by upload date (newest first)
        query = query.order_by("uploaded_at", direction="DESCENDING")
        
        # Apply pagination
        query = query.limit(limit).offset(offset)
        
        # Fetch results
        docs = query.stream()
        
        images = []
        for doc in docs:
            image_data = doc.to_dict()
            images.append({
                "image_id": image_data.get("image_id"),
                "thumbnail_url": image_data.get("thumbnail_url"),
                "uploaded_at": image_data.get("uploaded_at"),
                "meal_type": image_data.get("meal_type"),
                "status": image_data.get("status"),
                "detected_food": image_data.get("ml_analysis", {}).get("primary_food"),
                "calories": image_data.get("nutrition_data", {}).get("calories")
            })
        
        logger.info("Image history fetched", user_id=user_id, count=len(images))
        
        return {
            "status": "success",
            "data": {
                "images": images,
                "count": len(images),
                "limit": limit,
                "offset": offset
            }
        }
        
    except Exception as e:
        logger.error("Failed to fetch history", user_id=user_id, error=str(e))
        raise HTTPException(status_code=500, detail=f"Failed to fetch history: {str(e)}")


@router.delete("/{image_id}")
async def delete_food_image(
    image_id: str,
    user_id: str = Depends(get_current_user_id)
):
    """
    Delete a food image and its data.
    
    Removes image from storage and deletes database entry.
    
    Args:
        image_id: Image identifier
        user_id: Current user ID (from auth token)
        
    Returns:
        Deletion confirmation
    """
    try:
        logger.info("Deleting food image", image_id=image_id, user_id=user_id)
        
        db = get_db()
        image_ref = db.collection("food_images").document(image_id)
        image_doc = image_ref.get()
        
        if not image_doc.exists:
            raise HTTPException(status_code=404, detail="Image not found")
        
        image_data = image_doc.to_dict()
        
        # Verify ownership
        if image_data.get("user_id") != user_id:
            raise HTTPException(status_code=403, detail="Access denied")
        
        # Delete from storage
        storage_service = get_storage_service()
        storage_paths = [
            image_data.get("storage_path"),
            image_data.get("thumbnail_path", "").replace("/processed/", "/original/"),
            image_data.get("thumbnail_path", "").replace("/processed/", "/thumbnails/")
        ]
        
        await storage_service.delete_image(image_id, user_id, storage_paths)
        
        # Delete from database
        image_ref.delete()
        
        logger.info("Food image deleted successfully", image_id=image_id)
        
        return {
            "status": "success",
            "message": "Image deleted successfully",
            "image_id": image_id
        }
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error("Image deletion failed", image_id=image_id, error=str(e))
        raise HTTPException(status_code=500, detail=f"Deletion failed: {str(e)}")


@router.get("/stats")
async def get_user_stats(
    user_id: str = Depends(get_current_user_id)
):
    """
    Get user's food image statistics.
    
    Returns aggregate statistics about uploaded images.
    
    Args:
        user_id: Current user ID (from auth token)
        
    Returns:
        User statistics
    """
    try:
        logger.info("Fetching user stats", user_id=user_id)
        
        db = get_db()
        images_ref = db.collection("food_images").where("user_id", "==", user_id)
        
        # Count total images
        docs = list(images_ref.stream())
        total_images = len(docs)
        
        # Calculate stats
        total_calories = 0
        meal_type_counts = {}
        successful_analyses = 0
        
        for doc in docs:
            data = doc.to_dict()
            
            # Count by meal type
            meal_type = data.get("meal_type", "other")
            meal_type_counts[meal_type] = meal_type_counts.get(meal_type, 0) + 1
            
            # Sum calories
            nutrition = data.get("nutrition_data", {})
            if nutrition:
                total_calories += nutrition.get("calories", 0)
            
            # Count successful analyses
            if data.get("status") == ImageStatus.COMPLETED.value:
                successful_analyses += 1
        
        return {
            "status": "success",
            "data": {
                "total_images": total_images,
                "successful_analyses": successful_analyses,
                "total_calories_tracked": round(total_calories, 2),
                "meal_type_distribution": meal_type_counts,
                "success_rate": round(successful_analyses / total_images * 100, 2) if total_images > 0 else 0
            }
        }
        
    except Exception as e:
        logger.error("Failed to fetch user stats", user_id=user_id, error=str(e))
        raise HTTPException(status_code=500, detail=f"Failed to fetch stats: {str(e)}")
