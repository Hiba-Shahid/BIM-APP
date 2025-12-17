"""
Diet Recommendation Routes

API endpoints for intelligent diet recommendation system with
meal planning, food swapping, and personalized nutrition.
"""

from datetime import datetime
from typing import Any, Dict
import uuid
from fastapi import APIRouter, HTTPException, Depends, BackgroundTasks, Query
from fastapi.responses import JSONResponse
from structlog import get_logger

from backend.models.diet_models import (
    DietRecommendationRequest, DietPlanResponse, MealAlternativesRequest,
    MealAlternativesResponse, FoodSwapRequest, FoodSwapResponse,
    PlanSaveRequest, PlanSaveResponse, MealLogEntry, MealLogResponse,
    ShoppingListResponse, FoodSearchRequest, FoodSearchResponse,
    DietErrorResponse, DietStatusResponse, UserDietaryProfile
)
from backend.services.diet_engine import diet_engine
from backend.services.meal_swap_engine import meal_swap_engine
from backend.services.user_service import user_service
from backend.utils.supabase_auth import verify_supabase_token
from backend.utils.exceptions import ValidationError, DatabaseError, NotFoundError

logger = get_logger(__name__)

router = APIRouter(prefix="/diet", tags=["Diet Recommendations"])


def generate_correlation_id() -> str:
    """Generate unique correlation ID for request tracking."""
    return str(uuid.uuid4())


async def get_user_profile(current_user: Dict[str, Any]) -> Dict[str, Any]:
    """Get user profile for diet recommendations."""
    try:
        user_id = current_user.get("uid")
        user_data = await user_service.get_user_by_uid(user_id)
        
        if not user_data:
            raise NotFoundError("User profile not found")
        
        # Get profile data from profile service if available
        # For now, return basic user data
        return {
            "user_id": user_id,
            "email": user_data.get("email"),
            "weight": user_data.get("weight", 70),  # Default values
            "height": user_data.get("height", 170),
            "age": user_data.get("age", 30),
            "gender": user_data.get("gender", "female"),
            "diet_type": user_data.get("diet_type", "vegetarian"),
            "goal": user_data.get("goal", "maintenance"),
            "activity_level": user_data.get("activity_level", "moderate"),
            "country": user_data.get("country", "india"),
            "location": user_data.get("location", "mumbai"),
            "restrictions": user_data.get("restrictions", [])
        }
    except Exception as e:
        logger.error(f"Error getting user profile: {str(e)}")
        raise HTTPException(status_code=500, detail="Failed to retrieve user profile")


@router.post("/recommend", response_model=DietPlanResponse)
async def generate_diet_recommendation(
    request: DietRecommendationRequest,
    background_tasks: BackgroundTasks,
    current_user: Dict[str, Any] = Depends(verify_supabase_token)
) -> DietPlanResponse:
    """
    Generate personalized diet plan based on user profile and preferences.
    
    Creates a comprehensive meal plan with:
    - Personalized nutrition calculations
    - Weather-based adaptations
    - Country-specific food recommendations
    - Shopping lists and preparation tips
    """
    correlation_id = generate_correlation_id()
    logger.info(
        "Diet recommendation request",
        correlation_id=correlation_id,
        user_id=current_user.get("uid"),
        duration_days=request.duration_days
    )
    
    try:
        # Get user profile
        user_profile = await get_user_profile(current_user)
        
        # Add request preferences to profile
        preferences = {
            "excluded_foods": request.excluded_foods,
            "meal_preferences": request.meal_preferences,
            "custom_calorie_target": request.custom_calorie_target,
            "custom_macro_ratios": request.custom_macro_ratios,
            "custom_meal_distribution": request.custom_meal_distribution
        }
        
        # Generate diet plan
        diet_plan = await diet_engine.generate_diet_plan(
            user_profile["user_id"],
            user_profile,
            request.duration_days,
            preferences
        )
        
        logger.info(
            "Diet plan generated successfully",
            correlation_id=correlation_id,
            plan_id=diet_plan["plan_id"],
            total_meals=len(diet_plan["daily_plans"]) * len(diet_plan["daily_plans"][0]["meals"])
        )
        
        return DietPlanResponse(**diet_plan)
        
    except ValidationError as e:
        logger.warning("Diet recommendation validation error", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=400, detail=str(e))
    except Exception as e:
        logger.error("Diet recommendation error", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=500, detail="Failed to generate diet recommendation")


@router.get("/plan/{plan_id}", response_model=DietPlanResponse)
async def get_diet_plan(
    plan_id: str,
    current_user: Dict[str, Any] = Depends(verify_supabase_token)
) -> DietPlanResponse:
    """
    Retrieve existing diet plan by ID.
    
    Returns complete diet plan with progress tracking and
    suggestions based on current weather conditions.
    """
    correlation_id = generate_correlation_id()
    logger.info("Get diet plan request", correlation_id=correlation_id, plan_id=plan_id)
    
    try:
        user_id = current_user.get("uid")
        
        # Retrieve plan from database
        doc_ref = diet_engine.db.collection(diet_engine.diet_plans_collection).document(plan_id)
        doc = await diet_engine._run_async_operation(doc_ref.get)
        
        if not doc.exists:
            raise NotFoundError("Diet plan not found")
        
        plan_data = doc.to_dict()
        
        # Verify plan belongs to user
        if plan_data.get("user_id") != user_id:
            raise HTTPException(status_code=403, detail="Access denied to this plan")
        
        # Check for weather updates and add suggestions if needed
        current_weather = await diet_engine._get_current_weather(
            plan_data.get("weather_context", {}).get("location", "unknown")
        )
        
        # Add weather update suggestions if conditions changed significantly
        original_temp = plan_data.get("weather_context", {}).get("weather_data", {}).get("temperature", 20)
        current_temp = current_weather.get("temperature", 20)
        
        if abs(current_temp - original_temp) > 5:  # 5°C difference threshold
            plan_data["weather_updates"] = {
                "temperature_change": current_temp - original_temp,
                "suggestions": [
                    "Weather conditions have changed since plan creation",
                    "Consider adjusting food choices for current weather",
                    "Generate new alternatives if needed"
                ]
            }
        
        logger.info("Diet plan retrieved", correlation_id=correlation_id, plan_id=plan_id)
        
        return DietPlanResponse(**plan_data)
        
    except NotFoundError as e:
        logger.warning("Diet plan not found", correlation_id=correlation_id, plan_id=plan_id)
        raise HTTPException(status_code=404, detail=str(e))
    except Exception as e:
        logger.error("Error retrieving diet plan", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=500, detail="Failed to retrieve diet plan")


@router.post("/alternatives", response_model=MealAlternativesResponse)
async def get_meal_alternatives(
    request: MealAlternativesRequest,
    current_user: Dict[str, Any] = Depends(verify_supabase_token)
) -> MealAlternativesResponse:
    """
    Get alternative meal options for specific meal slot.
    
    Generates alternatives with similar nutrition profile while
    considering user preferences and dietary restrictions.
    """
    correlation_id = generate_correlation_id()
    logger.info(
        "Meal alternatives request",
        correlation_id=correlation_id,
        plan_id=request.plan_id,
        meal_type=request.meal_type
    )
    
    try:
        user_id = current_user.get("uid")
        
        # Get original meal details
        doc_ref = diet_engine.db.collection(diet_engine.diet_plans_collection).document(request.plan_id)
        doc = await diet_engine._run_async_operation(doc_ref.get)
        
        if not doc.exists:
            raise NotFoundError("Diet plan not found")
        
        plan_data = doc.to_dict()
        
        # Verify plan ownership
        if plan_data.get("user_id") != user_id:
            raise HTTPException(status_code=403, detail="Access denied to this plan")
        
        # Find the specific meal
        target_meal = None
        for daily_plan in plan_data.get("daily_plans", []):
            if daily_plan["day"] == request.day_number:
                for meal in daily_plan["meals"]:
                    if meal["meal_type"] == request.meal_type:
                        target_meal = meal
                        break
                break
        
        if not target_meal:
            raise NotFoundError("Meal not found in plan")
        
        # Get user preferences
        user_profile = await get_user_profile(current_user)
        
        # Get available foods for alternatives
        country_foods = diet_engine._get_country_food_database(user_profile.get("country", "india"))
        available_foods = []
        for category, foods in country_foods.get("food_categories", {}).items():
            available_foods.extend(foods)
        
        # Generate alternatives
        alternatives = await meal_swap_engine.generate_meal_alternatives(
            target_meal,
            available_foods,
            user_profile,
            request.num_alternatives
        )
        
        response_data = {
            "plan_id": request.plan_id,
            "meal_type": request.meal_type,
            "day_number": request.day_number,
            "alternatives": alternatives
        }
        
        logger.info(
            "Meal alternatives generated",
            correlation_id=correlation_id,
            alternatives_count=len(alternatives)
        )
        
        return MealAlternativesResponse(**response_data)
        
    except NotFoundError as e:
        logger.warning("Meal alternatives error", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=404, detail=str(e))
    except Exception as e:
        logger.error("Error generating meal alternatives", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=500, detail="Failed to generate meal alternatives")


@router.post("/swap", response_model=FoodSwapResponse)
async def swap_food_item(
    request: FoodSwapRequest,
    current_user: Dict[str, Any] = Depends(verify_supabase_token)
) -> FoodSwapResponse:
    """
    Swap specific food item in a meal while maintaining nutrition balance.
    
    Intelligently substitutes foods based on nutritional equivalence,
    dietary preferences, and preparation requirements.
    """
    correlation_id = generate_correlation_id()
    logger.info(
        "Food swap request",
        correlation_id=correlation_id,
        plan_id=request.plan_id,
        food_to_swap=request.food_to_swap
    )
    
    try:
        user_id = current_user.get("uid")
        
        # Get plan and meal details
        doc_ref = diet_engine.db.collection(diet_engine.diet_plans_collection).document(request.plan_id)
        doc = await diet_engine._run_async_operation(doc_ref.get)
        
        if not doc.exists:
            raise NotFoundError("Diet plan not found")
        
        plan_data = doc.to_dict()
        
        # Verify ownership
        if plan_data.get("user_id") != user_id:
            raise HTTPException(status_code=403, detail="Access denied")
        
        # Find target meal
        target_meal = None
        daily_plan_index = None
        meal_index = None
        
        for i, daily_plan in enumerate(plan_data.get("daily_plans", [])):
            if daily_plan["day"] == request.day_number:
                for j, meal in enumerate(daily_plan["meals"]):
                    if meal["meal_type"] == request.meal_type:
                        target_meal = meal
                        daily_plan_index = i
                        meal_index = j
                        break
                break
        
        if not target_meal:
            raise NotFoundError("Meal not found")
        
        # Get user preferences and available foods
        user_profile = await get_user_profile(current_user)
        country_foods = diet_engine._get_country_food_database(user_profile.get("country", "india"))
        available_foods = []
        for category, foods in country_foods.get("food_categories", {}).items():
            available_foods.extend(foods)
        
        # Perform swap
        swapped_meal = await meal_swap_engine.swap_meal_component(
            target_meal,
            request.food_to_swap,
            available_foods,
            user_profile
        )
        
        if not swapped_meal:
            raise ValidationError("Unable to find suitable food substitute")
        
        # Update plan in database
        plan_data["daily_plans"][daily_plan_index]["meals"][meal_index] = swapped_meal
        plan_data["updated_at"] = datetime.utcnow()
        
        await diet_engine._run_async_operation(doc_ref.set, plan_data, merge=True)
        
        # Find swapped food for response
        swapped_food = None
        for food in swapped_meal["foods"]:
            if food.get("swapped_from"):
                swapped_food = food
                break
        
        response_data = {
            "plan_id": request.plan_id,
            "original_food": request.food_to_swap,
            "swapped_food": swapped_food or {},
            "nutrition_impact": {
                "calorie_difference": swapped_meal["actual_calories"] - target_meal["actual_calories"],
                "macro_changes": {
                    macro: swapped_meal["actual_macros"].get(macro, 0) - target_meal["actual_macros"].get(macro, 0)
                    for macro in ["protein", "carbs", "fats"]
                }
            }
        }
        
        logger.info("Food swap completed", correlation_id=correlation_id, swapped_food=swapped_food)
        
        return FoodSwapResponse(**response_data)
        
    except (NotFoundError, ValidationError) as e:
        logger.warning("Food swap error", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=400, detail=str(e))
    except Exception as e:
        logger.error("Error swapping food", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=500, detail="Failed to swap food item")


@router.put("/plan/{plan_id}/save", response_model=PlanSaveResponse)
async def save_diet_plan(
    plan_id: str,
    request: PlanSaveRequest,
    current_user: Dict[str, Any] = Depends(verify_supabase_token)
) -> PlanSaveResponse:
    """
    Save or update diet plan in database.
    
    Allows marking favorites, adding notes, and applying modifications
    while maintaining version history.
    """
    correlation_id = generate_correlation_id()
    logger.info("Save diet plan request", correlation_id=correlation_id, plan_id=plan_id)
    
    try:
        user_id = current_user.get("uid")
        
        # Get existing plan
        doc_ref = diet_engine.db.collection(diet_engine.diet_plans_collection).document(plan_id)
        doc = await diet_engine._run_async_operation(doc_ref.get)
        
        if not doc.exists:
            raise NotFoundError("Diet plan not found")
        
        plan_data = doc.to_dict()
        
        # Verify ownership
        if plan_data.get("user_id") != user_id:
            raise HTTPException(status_code=403, detail="Access denied")
        
        # Apply modifications
        if request.plan_modifications:
            plan_data.update(request.plan_modifications)
        
        # Update metadata
        plan_data["updated_at"] = datetime.utcnow()
        plan_data["is_favorite"] = request.favorite
        plan_data["notes"] = request.notes
        
        # Create backup version if significant changes
        if request.plan_modifications:
            backup_data = plan_data.copy()
            backup_data["plan_id"] = f"{plan_id}_backup_{int(datetime.utcnow().timestamp())}"
            backup_data["is_backup"] = True
            backup_data["original_plan_id"] = plan_id
            
            backup_ref = diet_engine.db.collection(diet_engine.diet_plans_collection).document(backup_data["plan_id"])
            await diet_engine._run_async_operation(backup_ref.set, backup_data)
        
        # Save updated plan
        await diet_engine._run_async_operation(doc_ref.set, plan_data, merge=True)
        
        response_data = {
            "plan_id": plan_id,
            "updated_at": plan_data["updated_at"]
        }
        
        logger.info("Diet plan saved", correlation_id=correlation_id, plan_id=plan_id)
        
        return PlanSaveResponse(**response_data)
        
    except NotFoundError as e:
        logger.warning("Save plan error", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=404, detail=str(e))
    except Exception as e:
        logger.error("Error saving diet plan", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=500, detail="Failed to save diet plan")


@router.get("/plan/{plan_id}/shopping-list", response_model=ShoppingListResponse)
async def get_shopping_list(
    plan_id: str,
    current_user: Dict[str, Any] = Depends(verify_supabase_token)
) -> ShoppingListResponse:
    """
    Get comprehensive shopping list for diet plan.
    
    Returns categorized shopping list with quantities,
    storage tips, and cost estimates.
    """
    correlation_id = generate_correlation_id()
    logger.info("Shopping list request", correlation_id=correlation_id, plan_id=plan_id)
    
    try:
        user_id = current_user.get("uid")
        
        # Get plan data
        doc_ref = diet_engine.db.collection(diet_engine.diet_plans_collection).document(plan_id)
        doc = await diet_engine._run_async_operation(doc_ref.get)
        
        if not doc.exists:
            raise NotFoundError("Diet plan not found")
        
        plan_data = doc.to_dict()
        
        # Verify ownership
        if plan_data.get("user_id") != user_id:
            raise HTTPException(status_code=403, detail="Access denied")
        
        # Get shopping list from plan
        shopping_list = plan_data.get("shopping_list", {})
        
        # Convert to response format
        formatted_shopping_list = {}
        total_items = 0
        
        for category, items in shopping_list.items():
            formatted_items = []
            for item in items:
                formatted_items.append({
                    "name": item["name"],
                    "quantity": item["quantity"],
                    "unit": item["unit"],
                    "category": category,
                    "storage_tips": f"Store {item['name']} properly to maintain freshness"
                })
                total_items += 1
            formatted_shopping_list[category] = formatted_items
        
        response_data = {
            "plan_id": plan_id,
            "shopping_list": formatted_shopping_list,
            "total_items": total_items,
            "preparation_tips": [
                "Shop for fresh items closer to consumption date",
                "Buy non-perishables in bulk when possible",
                "Check seasonal availability for better prices",
                "Consider meal prep containers for portion storage"
            ]
        }
        
        logger.info("Shopping list retrieved", correlation_id=correlation_id, total_items=total_items)
        
        return ShoppingListResponse(**response_data)
        
    except NotFoundError as e:
        logger.warning("Shopping list error", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=404, detail=str(e))
    except Exception as e:
        logger.error("Error getting shopping list", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=500, detail="Failed to retrieve shopping list")


@router.post("/log-meal", response_model=MealLogResponse)
async def log_meal_consumption(
    meal_log: MealLogEntry,
    current_user: Dict[str, Any] = Depends(verify_supabase_token)
) -> MealLogResponse:
    """
    Log meal consumption for adherence tracking.
    
    Records actual food consumption and updates plan
    adherence metrics for progress monitoring.
    """
    correlation_id = generate_correlation_id()
    logger.info("Meal log request", correlation_id=correlation_id, plan_id=meal_log.plan_id)
    
    try:
        user_id = current_user.get("uid")
        
        # Verify user ID matches
        if meal_log.user_id != user_id:
            raise HTTPException(status_code=403, detail="User ID mismatch")
        
        # Create log entry
        log_id = f"log_{user_id}_{int(datetime.utcnow().timestamp())}"
        log_data = meal_log.dict()
        log_data["log_id"] = log_id
        log_data["logged_at"] = datetime.utcnow()
        
        # Save to meal history collection
        log_ref = diet_engine.db.collection(diet_engine.meal_history_collection).document(log_id)
        await diet_engine._run_async_operation(log_ref.set, log_data)
        
        # Update plan adherence
        plan_ref = diet_engine.db.collection(diet_engine.diet_plans_collection).document(meal_log.plan_id)
        plan_doc = await diet_engine._run_async_operation(plan_ref.get)
        
        adherence_updated = False
        completion_percentage = 0.0
        
        if plan_doc.exists:
            plan_data = plan_doc.to_dict()
            adherence_data = plan_data.get("adherence_tracking", {})
            
            # Increment meals completed
            meals_completed = adherence_data.get("meals_completed", 0) + 1
            total_meals = adherence_data.get("total_meals", 1)
            completion_percentage = (meals_completed / total_meals) * 100
            
            # Update adherence tracking
            adherence_data.update({
                "meals_completed": meals_completed,
                "completion_percentage": round(completion_percentage, 1),
                "last_logged": datetime.utcnow()
            })
            
            await diet_engine._run_async_operation(
                plan_ref.update, {"adherence_tracking": adherence_data}
            )
            adherence_updated = True
        
        response_data = {
            "log_id": log_id,
            "adherence_updated": adherence_updated,
            "completion_percentage": completion_percentage
        }
        
        logger.info("Meal logged successfully", correlation_id=correlation_id, log_id=log_id)
        
        return MealLogResponse(**response_data)
        
    except Exception as e:
        logger.error("Error logging meal", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=500, detail="Failed to log meal consumption")


@router.get("/search-foods", response_model=FoodSearchResponse)
async def search_foods(
    query: str = Query(..., min_length=1, max_length=100),
    category: str = Query(None),
    diet_type: str = Query(None),
    meal_type: str = Query(None),
    country: str = Query("india"),
    limit: int = Query(20, ge=1, le=50),
    current_user: Dict[str, Any] = Depends(verify_supabase_token)
) -> FoodSearchResponse:
    """
    Search for foods in the database.
    
    Provides filtered search results based on user preferences,
    dietary restrictions, and nutritional requirements.
    """
    correlation_id = generate_correlation_id()
    logger.info("Food search request", correlation_id=correlation_id, query=query)
    
    try:
        # Get country food database
        country_foods = diet_engine._get_country_food_database(country)
        all_foods = []
        
        for category_name, foods in country_foods.get("food_categories", {}).items():
            all_foods.extend(foods)
        
        # Filter foods based on search criteria
        filtered_foods = []
        query_lower = query.lower()
        
        for food in all_foods:
            # Text search in name and local names
            name_match = query_lower in food.get("name", "").lower()
            local_names_match = any(
                query_lower in name.lower() 
                for name in food.get("local_names", [])
            )
            tags_match = any(
                query_lower in tag.lower()
                for tag in food.get("tags", [])
            )
            
            if not (name_match or local_names_match or tags_match):
                continue
            
            # Apply filters
            if category and food.get("category") != category:
                continue
            
            if diet_type and diet_type not in food.get("diet_compatibility", []):
                continue
            
            if meal_type and meal_type not in food.get("meal_suitability", []):
                continue
            
            filtered_foods.append(food)
        
        # Sort by popularity score
        filtered_foods.sort(key=lambda x: x.get("popularity_score", 0), reverse=True)
        
        # Limit results
        results = filtered_foods[:limit]
        
        # Generate search suggestions
        suggestions = []
        if len(results) < 5:
            suggestions = [
                "Try broader search terms",
                "Check spelling of food names",
                "Use local food names",
                "Try searching by food category"
            ]
        
        response_data = {
            "query": query,
            "total_results": len(results),
            "foods": results,
            "suggestions": suggestions
        }
        
        logger.info("Food search completed", correlation_id=correlation_id, results_count=len(results))
        
        return FoodSearchResponse(**response_data)
        
    except Exception as e:
        logger.error("Error searching foods", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=500, detail="Failed to search foods")


@router.get("/user-plans")
async def get_user_diet_plans(
    status: str = Query("active", regex="^(active|completed|draft|all)$"),
    limit: int = Query(10, ge=1, le=50),
    current_user: Dict[str, Any] = Depends(verify_supabase_token)
) -> Dict[str, Any]:
    """
    Get user's diet plans with filtering options.
    
    Returns user's diet plans filtered by status with
    summary information and progress tracking.
    """
    correlation_id = generate_correlation_id()
    logger.info("User plans request", correlation_id=correlation_id, status=status)
    
    try:
        user_id = current_user.get("uid")
        
        # Query user's plans
        plans_ref = diet_engine.db.collection(diet_engine.diet_plans_collection)
        query = plans_ref.where("user_id", "==", user_id)
        
        if status != "all":
            query = query.where("status", "==", status)
        
        query = query.order_by("created_at", direction="DESCENDING").limit(limit)
        
        docs = await diet_engine._run_async_operation(query.get)
        
        plans = []
        for doc in docs:
            plan_data = doc.to_dict()
            
            # Create summary
            plan_summary = {
                "plan_id": plan_data["plan_id"],
                "created_at": plan_data["created_at"],
                "duration_days": plan_data["duration_days"],
                "status": plan_data["status"],
                "diet_type": plan_data.get("user_profile", {}).get("diet_type"),
                "goal": plan_data.get("user_profile", {}).get("goal"),
                "completion_percentage": plan_data.get("adherence_tracking", {}).get("completion_percentage", 0),
                "is_favorite": plan_data.get("is_favorite", False),
                "notes": plan_data.get("notes", "")
            }
            plans.append(plan_summary)
        
        response_data = {
            "success": True,
            "user_id": user_id,
            "total_plans": len(plans),
            "plans": plans,
            "correlation_id": correlation_id
        }
        
        logger.info("User plans retrieved", correlation_id=correlation_id, plans_count=len(plans))
        
        return response_data
        
    except Exception as e:
        logger.error("Error getting user plans", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=500, detail="Failed to retrieve user plans")


@router.delete("/plan/{plan_id}")
async def delete_diet_plan(
    plan_id: str,
    current_user: Dict[str, Any] = Depends(verify_supabase_token)
) -> DietStatusResponse:
    """
    Delete diet plan and associated data.
    
    Removes plan from database while preserving meal history
    for analytics and learning purposes.
    """
    correlation_id = generate_correlation_id()
    logger.info("Delete plan request", correlation_id=correlation_id, plan_id=plan_id)
    
    try:
        user_id = current_user.get("uid")
        
        # Get plan to verify ownership
        doc_ref = diet_engine.db.collection(diet_engine.diet_plans_collection).document(plan_id)
        doc = await diet_engine._run_async_operation(doc_ref.get)
        
        if not doc.exists:
            raise NotFoundError("Diet plan not found")
        
        plan_data = doc.to_dict()
        
        # Verify ownership
        if plan_data.get("user_id") != user_id:
            raise HTTPException(status_code=403, detail="Access denied")
        
        # Delete plan
        await diet_engine._run_async_operation(doc_ref.delete)
        
        response_data = {
            "message": "Diet plan deleted successfully",
            "data": {"plan_id": plan_id, "deleted_at": datetime.utcnow()},
            "correlation_id": correlation_id
        }
        
        logger.info("Diet plan deleted", correlation_id=correlation_id, plan_id=plan_id)
        
        return DietStatusResponse(**response_data)
        
    except NotFoundError as e:
        logger.warning("Delete plan error", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=404, detail=str(e))
    except Exception as e:
        logger.error("Error deleting diet plan", correlation_id=correlation_id, error=str(e))
        raise HTTPException(status_code=500, detail="Failed to delete diet plan")