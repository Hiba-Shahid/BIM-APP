"""
Food Analysis Service

Complete pipeline for analyzing food images: recognition + nutrition lookup.
"""

from datetime import datetime
from typing import Optional, Dict
from structlog import get_logger

from models.food_image_model import (
    FoodImageModel,
    ImageStatus,
    MLAnalysis,
    NutritionData
)
from services.food_recognition_service import get_recognition_service
from services.nutrition_service import get_nutrition_service
# Database access now handled directly via Supabase client
# from config import get_db  # Firebase removed

logger = get_logger(__name__)


class FoodAnalysisService:
    """Service for complete food image analysis pipeline."""
    
    def __init__(self):
        """Initialize food analysis service."""
        self.recognition_service = get_recognition_service()
        self.nutrition_service = get_nutrition_service()
        self.db = get_db()
        logger.info("Food analysis service initialized")
    
    async def analyze_food_image(
        self,
        image_id: str,
        image_url: str,
        user_id: str
    ) -> Dict:
        """
        Complete food image analysis pipeline.
        
        Steps:
        1. Update status to 'analyzing'
        2. Run ML food recognition
        3. Fetch nutrition data
        4. Update database with results
        5. Return complete analysis
        
        Args:
            image_id: Image identifier
            image_url: URL of image to analyze
            user_id: User identifier
            
        Returns:
            Complete analysis results
        """
        try:
            # Update status to analyzing
            await self._update_image_status(image_id, ImageStatus.ANALYZING)
            
            logger.info("Starting food image analysis", image_id=image_id, user_id=user_id)
            
            # Step 1: Run ML food recognition
            recognition_result = await self.recognition_service.analyze_food_image(
                image_url=image_url
            )
            
            if not recognition_result.get("primary_food"):
                # No food detected
                await self._update_image_status(
                    image_id,
                    ImageStatus.FAILED,
                    error_message="No food detected in image"
                )
                return {
                    "success": False,
                    "error": "No food detected in image",
                    "confidence": 0.0
                }
            
            primary_food = recognition_result["primary_food"]
            confidence = recognition_result["confidence_score"]
            
            logger.info(
                "Food recognition complete",
                image_id=image_id,
                primary_food=primary_food,
                confidence=confidence
            )
            
            # Step 2: Create ML analysis object
            ml_analysis = MLAnalysis(
                detected_foods=recognition_result["detected_foods"],
                primary_food=primary_food,
                confidence_score=confidence,
                labels=recognition_result["all_labels"],
                analyzed_at=datetime.utcnow()
            )
            
            # Step 3: Fetch nutrition data
            nutrition_data = None
            try:
                nutrition_data = await self.nutrition_service.get_nutrition_by_food_name(
                    food_name=primary_food
                )
                
                if nutrition_data:
                    logger.info(
                        "Nutrition data retrieved",
                        image_id=image_id,
                        food_name=nutrition_data.food_name,
                        calories=nutrition_data.calories
                    )
                else:
                    logger.warning(
                        "No nutrition data found",
                        image_id=image_id,
                        food_name=primary_food
                    )
            except Exception as e:
                logger.error(
                    "Nutrition lookup failed",
                    image_id=image_id,
                    error=str(e)
                )
            
            # Step 4: Update database with complete results
            await self._save_analysis_results(
                image_id=image_id,
                ml_analysis=ml_analysis,
                nutrition_data=nutrition_data,
                status=ImageStatus.COMPLETED
            )
            
            logger.info("Food image analysis complete", image_id=image_id)
            
            # Step 5: Return complete results
            return {
                "success": True,
                "image_id": image_id,
                "detected_food": {
                    "name": primary_food,
                    "confidence": confidence,
                    "alternatives": [food.name for food in recognition_result["detected_foods"][1:4]]
                },
                "nutrition": nutrition_data.dict() if nutrition_data else None,
                "ml_analysis": ml_analysis.dict(),
                "status": ImageStatus.COMPLETED
            }
            
        except Exception as e:
            logger.error("Food image analysis failed", image_id=image_id, error=str(e))
            
            # Update status to failed
            await self._update_image_status(
                image_id,
                ImageStatus.FAILED,
                error_message=str(e)
            )
            
            return {
                "success": False,
                "image_id": image_id,
                "error": str(e),
                "status": ImageStatus.FAILED
            }
    
    async def reanalyze_with_correction(
        self,
        image_id: str,
        corrected_food_name: str,
        user_id: str
    ) -> Dict:
        """
        Reanalyze with user-provided correction.
        
        Args:
            image_id: Image identifier
            corrected_food_name: User-corrected food name
            user_id: User identifier
            
        Returns:
            Updated analysis results
        """
        try:
            logger.info(
                "Reanalyzing with correction",
                image_id=image_id,
                corrected_food=corrected_food_name
            )
            
            # Fetch new nutrition data
            nutrition_data = await self.nutrition_service.get_nutrition_by_food_name(
                food_name=corrected_food_name
            )
            
            if not nutrition_data:
                return {
                    "success": False,
                    "error": f"No nutrition data found for '{corrected_food_name}'"
                }
            
            # Get current image document
            image_ref = self.db.collection("food_images").document(image_id)
            image_doc = image_ref.get()
            
            if not image_doc.exists:
                return {
                    "success": False,
                    "error": "Image not found"
                }
            
            # Store original prediction for ML training
            image_data = image_doc.to_dict()
            original_prediction = None
            if image_data.get("ml_analysis"):
                original_prediction = image_data["ml_analysis"].get("primary_food")
            
            # Update with correction
            from models.food_image_model import UserCorrection
            user_correction = UserCorrection(
                corrected_food_name=corrected_food_name,
                corrected_at=datetime.utcnow(),
                is_correct=True,
                original_prediction=original_prediction
            )
            
            # Update database
            image_ref.update({
                "nutrition_data": nutrition_data.dict(),
                "user_correction": user_correction.dict(),
                "analyzed_at": datetime.utcnow()
            })
            
            # Store for ML training
            await self._store_training_data(
                image_id=image_id,
                user_id=user_id,
                predicted_food=original_prediction or "unknown",
                actual_food=corrected_food_name,
                confidence_score=image_data.get("ml_analysis", {}).get("confidence_score", 0.0)
            )
            
            logger.info(
                "Reanalysis with correction complete",
                image_id=image_id,
                corrected_food=corrected_food_name
            )
            
            return {
                "success": True,
                "image_id": image_id,
                "corrected_food": corrected_food_name,
                "nutrition": nutrition_data.dict(),
                "user_correction": user_correction.dict()
            }
            
        except Exception as e:
            logger.error("Reanalysis with correction failed", image_id=image_id, error=str(e))
            return {
                "success": False,
                "error": str(e)
            }
    
    async def _update_image_status(
        self,
        image_id: str,
        status: ImageStatus,
        error_message: Optional[str] = None
    ):
        """Update image processing status in database."""
        try:
            image_ref = self.db.collection("food_images").document(image_id)
            update_data = {
                "status": status.value,
                "analyzed_at": datetime.utcnow()
            }
            
            if error_message:
                update_data["error_message"] = error_message
            
            image_ref.update(update_data)
            
        except Exception as e:
            logger.error("Failed to update image status", image_id=image_id, error=str(e))
    
    async def _save_analysis_results(
        self,
        image_id: str,
        ml_analysis: MLAnalysis,
        nutrition_data: Optional[NutritionData],
        status: ImageStatus
    ):
        """Save complete analysis results to database."""
        try:
            image_ref = self.db.collection("food_images").document(image_id)
            
            update_data = {
                "ml_analysis": ml_analysis.dict(),
                "status": status.value,
                "analyzed_at": datetime.utcnow()
            }
            
            if nutrition_data:
                update_data["nutrition_data"] = nutrition_data.dict()
            
            image_ref.update(update_data)
            
        except Exception as e:
            logger.error("Failed to save analysis results", image_id=image_id, error=str(e))
            raise
    
    async def _store_training_data(
        self,
        image_id: str,
        user_id: str,
        predicted_food: str,
        actual_food: str,
        confidence_score: float
    ):
        """Store ML training data from user corrections."""
        try:
            training_ref = self.db.collection("ml_training_data")
            
            training_data = {
                "image_id": image_id,
                "user_id": user_id,
                "predicted_food": predicted_food,
                "actual_food": actual_food,
                "confidence_score": confidence_score,
                "created_at": datetime.utcnow()
            }
            
            training_ref.add(training_data)
            
            logger.info(
                "Training data stored",
                image_id=image_id,
                predicted=predicted_food,
                actual=actual_food
            )
            
        except Exception as e:
            logger.error("Failed to store training data", error=str(e))
    
    async def get_analysis_status(self, image_id: str) -> Optional[Dict]:
        """
        Get current analysis status for an image.
        
        Args:
            image_id: Image identifier
            
        Returns:
            Analysis status and results
        """
        try:
            image_ref = self.db.collection("food_images").document(image_id)
            image_doc = image_ref.get()
            
            if not image_doc.exists:
                return None
            
            image_data = image_doc.to_dict()
            
            return {
                "image_id": image_id,
                "status": image_data.get("status"),
                "ml_analysis": image_data.get("ml_analysis"),
                "nutrition_data": image_data.get("nutrition_data"),
                "user_correction": image_data.get("user_correction"),
                "analyzed_at": image_data.get("analyzed_at"),
                "error_message": image_data.get("error_message")
            }
            
        except Exception as e:
            logger.error("Failed to get analysis status", image_id=image_id, error=str(e))
            return None


# Singleton instance
_analysis_service: Optional[FoodAnalysisService] = None


def get_analysis_service() -> FoodAnalysisService:
    """Get food analysis service singleton instance."""
    global _analysis_service
    if _analysis_service is None:
        _analysis_service = FoodAnalysisService()
    return _analysis_service
