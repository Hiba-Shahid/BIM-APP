"""Admin Statistics Dashboard Routes"""
from fastapi import APIRouter, Depends, Query
from typing import Optional
from datetime import datetime, timedelta
from structlog import get_logger
from models.admin_models import Permission, OverviewStats
from utils.admin_auth import require_permission
# Firebase import removed firestore

logger = get_logger(__name__)
router = APIRouter(prefix="/admin/stats", tags=["Admin - Statistics"])

@router.get("/overview", response_model=OverviewStats)
async def get_overview_stats(
    admin = Depends(require_permission(Permission.VIEW_ANALYTICS))
):
    """Get overall system statistics"""
    db = firestore.client()
    now = datetime.utcnow()
    
    # Calculate stats
    users = db.collection("users").get()
    total_users = len(users)
    
    today_start = datetime(now.year, now.month, now.day)
    week_ago = now - timedelta(days=7)
    month_ago = now - timedelta(days=30)
    
    new_today = sum(1 for u in users if u.to_dict().get("created_at", now) >= today_start)
    new_week = sum(1 for u in users if u.to_dict().get("created_at", now) >= week_ago)
    new_month = sum(1 for u in users if u.to_dict().get("created_at", now) >= month_ago)
    
    active_7d = sum(1 for u in users if u.to_dict().get("last_active", datetime.min) >= week_ago)
    active_30d = sum(1 for u in users if u.to_dict().get("last_active", datetime.min) >= month_ago)
    
    diet_plans = len(db.collection("diet_plans").get())
    meals = len(db.collection("daily_logs").get())
    food_images = len(db.collection("food_images").get())
    food_items = len(db.collection("food_items").get())
    templates = len(db.collection("diet_templates").get())
    
    avg_meals = meals / total_users if total_users > 0 else 0
    
    return OverviewStats(
        total_users=total_users,
        new_users_today=new_today,
        new_users_week=new_week,
        new_users_month=new_month,
        active_users_7d=active_7d,
        active_users_30d=active_30d,
        total_diet_plans=diet_plans,
        total_meals_logged=meals,
        total_food_images=food_images,
        total_food_items=food_items,
        total_templates=templates,
        avg_meals_per_user=round(avg_meals, 2),
        timestamp=now
    )

@router.get("/users/{user_id}")
async def get_user_stats(
    user_id: str,
    admin = Depends(require_permission(Permission.VIEW_ANALYTICS))
):
    """Get individual user statistics"""
    db = firestore.client()
    
    user_doc = db.collection("users").document(user_id).get()
    if not user_doc.exists:
        return {"error": "User not found"}
    
    user_data = user_doc.to_dict()
    
    # Get user activity
    meals = db.collection("daily_logs").where("user_id", "==", user_id).get()
    diet_plans = db.collection("diet_plans").where("user_id", "==", user_id).get()
    
    return {
        "user": user_data,
        "meals_logged": len(meals),
        "diet_plans_created": len(diet_plans),
        "last_active": user_data.get("last_active"),
        "created_at": user_data.get("created_at")
    }
