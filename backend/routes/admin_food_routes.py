"""
Admin Food Items Management Routes

CRUD operations for food items with bulk import/export capabilities.
"""

from fastapi import APIRouter, HTTPException, status, Depends, UploadFile, File, Request, Query
from typing import Optional, List
import uuid
import csv
import io
from datetime import datetime
from structlog import get_logger

from models.food_model import FoodItemModel, FoodCreateModel, FoodUpdateModel, FoodCategory
from models.admin_models import AdminAction, ResourceType, BulkOperationResult
from services.food_service import food_service
from services.admin_service import admin_service
from utils.admin_auth import require_permission, get_current_admin, get_request_metadata
from models.admin_models import Permission

logger = get_logger(__name__)
router = APIRouter(prefix="/admin/food-items", tags=["Admin - Food Items"])


@router.post("", status_code=status.HTTP_201_CREATED)
async def create_food_item(
    food_data: FoodCreateModel,
    request: Request,
    admin = Depends(require_permission(Permission.MANAGE_FOODS))
):
    """Create a new food item"""
    try:
        # Create food item
        food_item = await food_service.create_food_item(food_data)
        
        # Log action
        metadata = await get_request_metadata(request)
        await admin_service.log_action(
            admin_id=admin.admin_id,
            action=AdminAction.CREATE_FOOD,
            resource_type=ResourceType.FOOD_ITEM,
            resource_id=food_item.food_id,
            ip_address=metadata.get("ip_address"),
            description=f"Created food item: {food_item.name}"
        )
        
        return food_item
        
    except Exception as e:
        logger.error(f"Error creating food item: {str(e)}")
        raise HTTPException(status_code=500, detail=str(e))


@router.get("")
async def list_food_items(
    search: Optional[str] = None,
    category: Optional[FoodCategory] = None,
    status: Optional[str] = "active",
    page: int = Query(1, ge=1),
    limit: int = Query(50, ge=1, le=100),
    admin = Depends(require_permission(Permission.VIEW_FOODS))
):
    """List all food items with filtering"""
    return await food_service.search_food_items(
        query=search,
        category=category,
        page=page,
        limit=limit
    )


@router.get("/{food_id}")
async def get_food_item(
    food_id: str,
    admin = Depends(require_permission(Permission.VIEW_FOODS))
):
    """Get specific food item details"""
    food_item = await food_service.get_food_by_id(food_id)
    if not food_item:
        raise HTTPException(status_code=404, detail="Food item not found")
    return food_item


@router.put("/{food_id}")
async def update_food_item(
    food_id: str,
    food_data: FoodUpdateModel,
    request: Request,
    admin = Depends(require_permission(Permission.MANAGE_FOODS))
):
    """Update food item"""
    try:
        # Get old data for change tracking
        old_food = await food_service.get_food_by_id(food_id)
        if not old_food:
            raise HTTPException(status_code=404, detail="Food item not found")
        
        # Update food item
        updated_food = await food_service.update_food_item(food_id, food_data)
        
        # Log action with changes
        metadata = await get_request_metadata(request)
        await admin_service.log_action(
            admin_id=admin.admin_id,
            action=AdminAction.UPDATE_FOOD,
            resource_type=ResourceType.FOOD_ITEM,
            resource_id=food_id,
            changes={"old": old_food.dict(), "new": updated_food.dict()},
            ip_address=metadata.get("ip_address"),
            description=f"Updated food item: {updated_food.name}"
        )
        
        return updated_food
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error updating food item: {str(e)}")
        raise HTTPException(status_code=500, detail=str(e))


@router.delete("/{food_id}")
async def delete_food_item(
    food_id: str,
    request: Request,
    admin = Depends(require_permission(Permission.DELETE_FOODS)),
    force: bool = False
):
    """Delete food item (soft delete by default)"""
    try:
        # Check if food is in use (implement this in food_service)
        food_item = await food_service.get_food_by_id(food_id)
        if not food_item:
            raise HTTPException(status_code=404, detail="Food item not found")
        
        # Soft delete
        await food_service.delete_food_item(food_id, soft=not force)
        
        # Log action
        metadata = await get_request_metadata(request)
        await admin_service.log_action(
            admin_id=admin.admin_id,
            action=AdminAction.DELETE_FOOD,
            resource_type=ResourceType.FOOD_ITEM,
            resource_id=food_id,
            ip_address=metadata.get("ip_address"),
            metadata={"force": force, "food_name": food_item.name}
        )
        
        return {"message": "Food item deleted successfully"}
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error deleting food item: {str(e)}")
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/bulk-import")
async def bulk_import_foods(
    file: UploadFile,
    request: Request,
    admin = Depends(require_permission(Permission.BULK_IMPORT_FOODS))
):
    """Bulk import food items from CSV"""
    try:
        start_time = datetime.utcnow()
        
        # Read CSV file
        contents = await file.read()
        csv_data = contents.decode('utf-8')
        csv_reader = csv.DictReader(io.StringIO(csv_data))
        
        success_count = 0
        failed_items = []
        
        for row in csv_reader:
            try:
                # Validate and create food item
                food_data = FoodCreateModel(
                    name=row.get('name'),
                    category=FoodCategory(row.get('category')),
                    calories=float(row.get('calories', 0)),
                    protein=float(row.get('protein', 0)),
                    carbs=float(row.get('carbs', 0)),
                    fats=float(row.get('fats', 0)),
                    fiber=float(row.get('fiber', 0)) if row.get('fiber') else None
                )
                
                await food_service.create_food_item(food_data)
                success_count += 1
                
            except Exception as e:
                failed_items.append({
                    "row": row,
                    "error": str(e)
                })
        
        end_time = datetime.utcnow()
        processing_time = int((end_time - start_time).total_seconds() * 1000)
        
        # Log bulk import
        metadata = await get_request_metadata(request)
        await admin_service.log_action(
            admin_id=admin.admin_id,
            action=AdminAction.BULK_IMPORT_FOODS,
            resource_type=ResourceType.FOOD_ITEM,
            ip_address=metadata.get("ip_address"),
            metadata={
                "total_items": success_count + len(failed_items),
                "success_count": success_count,
                "failed_count": len(failed_items)
            }
        )
        
        return BulkOperationResult(
            total_items=success_count + len(failed_items),
            success_count=success_count,
            failed_count=len(failed_items),
            failed_items=failed_items,
            processing_time_ms=processing_time
        )
        
    except Exception as e:
        logger.error(f"Bulk import error: {str(e)}")
        raise HTTPException(status_code=500, detail=str(e))
