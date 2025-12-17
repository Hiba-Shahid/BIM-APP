"""
Food Recognition Service

Uses Google Cloud Vision API to identify food items from images.
"""

import os
from typing import List, Dict, Optional, Tuple
from google.cloud import vision
from google.oauth2 import service_account
from structlog import get_logger

from config.settings import get_settings
from models.food_image_model import DetectedFood

logger = get_logger(__name__)
settings = get_settings()


class FoodRecognitionService:
    """Service for AI-powered food recognition using Google Cloud Vision."""
    
    # Food-related keywords to prioritize
    FOOD_KEYWORDS = {
        "food", "meal", "dish", "cuisine", "breakfast", "lunch", "dinner",
        "snack", "dessert", "appetizer", "entree", "protein", "vegetable",
        "fruit", "grain", "dairy", "meat", "seafood", "poultry", "beverage"
    }
    
    # Generic labels to exclude
    EXCLUDE_LABELS = {
        "food", "dish", "cuisine", "tableware", "ingredient", "recipe",
        "plate", "bowl", "table", "hand", "person", "indoor", "outdoor"
    }
    
    # Minimum confidence threshold
    MIN_CONFIDENCE = 0.5
    PREFERRED_CONFIDENCE = 0.7
    
    def __init__(self):
        """Initialize Google Cloud Vision client."""
        try:
            # Use Firebase credentials for Google Cloud Vision
            credentials_path = os.getenv("GOOGLE_APPLICATION_CREDENTIALS")
            if credentials_path and os.path.exists(credentials_path):
                credentials = service_account.Credentials.from_service_account_file(
                    credentials_path
                )
                self.client = vision.ImageAnnotatorClient(credentials=credentials)
            else:
                # Fall back to default credentials
                self.client = vision.ImageAnnotatorClient()
            
            logger.info("Food recognition service initialized")
        except Exception as e:
            logger.error("Failed to initialize Vision API client", error=str(e))
            raise
    
    def is_food_related(self, label: str) -> bool:
        """
        Check if label is food-related.
        
        Args:
            label: Label text
            
        Returns:
            True if food-related
        """
        label_lower = label.lower()
        
        # Check if contains food keywords
        for keyword in self.FOOD_KEYWORDS:
            if keyword in label_lower:
                return True
        
        return False
    
    def should_exclude_label(self, label: str) -> bool:
        """
        Check if label should be excluded (too generic).
        
        Args:
            label: Label text
            
        Returns:
            True if should be excluded
        """
        label_lower = label.lower()
        return label_lower in self.EXCLUDE_LABELS
    
    def filter_food_labels(
        self,
        labels: List[vision.EntityAnnotation]
    ) -> List[Tuple[str, float]]:
        """
        Filter and rank labels for food items.
        
        Args:
            labels: Raw labels from Vision API
            
        Returns:
            List of (label, confidence) tuples
        """
        filtered = []
        
        for label in labels:
            label_text = label.description
            confidence = label.score
            
            # Skip if confidence too low
            if confidence < self.MIN_CONFIDENCE:
                continue
            
            # Skip if should be excluded
            if self.should_exclude_label(label_text):
                continue
            
            # Add if food-related or high confidence
            if self.is_food_related(label_text) or confidence >= self.PREFERRED_CONFIDENCE:
                filtered.append((label_text, confidence))
        
        # Sort by confidence (highest first)
        filtered.sort(key=lambda x: x[1], reverse=True)
        
        return filtered
    
    def select_primary_food(
        self,
        filtered_labels: List[Tuple[str, float]]
    ) -> Optional[Tuple[str, float]]:
        """
        Select the most likely primary food item.
        
        Args:
            filtered_labels: Filtered and sorted labels
            
        Returns:
            Tuple of (food_name, confidence) or None
        """
        if not filtered_labels:
            return None
        
        # Get the highest confidence food-specific label
        for label, confidence in filtered_labels:
            # Skip very generic terms
            if not self.should_exclude_label(label):
                return (label, confidence)
        
        # If all are generic, return the first one
        return filtered_labels[0] if filtered_labels else None
    
    async def analyze_food_image(
        self,
        image_url: Optional[str] = None,
        image_content: Optional[bytes] = None
    ) -> Dict:
        """
        Analyze food image using Google Cloud Vision API.
        
        Args:
            image_url: URL of image to analyze
            image_content: Raw image bytes
            
        Returns:
            Dictionary with analysis results
        """
        try:
            # Prepare image
            if image_url:
                image = vision.Image()
                image.source.image_uri = image_url
            elif image_content:
                image = vision.Image(content=image_content)
            else:
                raise ValueError("Either image_url or image_content must be provided")
            
            # Perform label detection
            response = self.client.label_detection(image=image)
            
            if response.error.message:
                raise Exception(f"Vision API error: {response.error.message}")
            
            labels = response.label_annotations
            
            logger.info(
                "Vision API analysis complete",
                total_labels=len(labels),
                labels=[l.description for l in labels[:5]]
            )
            
            # Filter and process labels
            filtered_labels = self.filter_food_labels(labels)
            
            # Select primary food
            primary = self.select_primary_food(filtered_labels)
            
            # Create detected food items
            detected_foods = [
                DetectedFood(name=label, confidence=conf)
                for label, conf in filtered_labels[:5]  # Top 5
            ]
            
            result = {
                "detected_foods": detected_foods,
                "primary_food": primary[0] if primary else None,
                "confidence_score": primary[1] if primary else 0.0,
                "all_labels": [label for label, _ in filtered_labels],
                "raw_label_count": len(labels),
                "filtered_label_count": len(filtered_labels)
            }
            
            logger.info(
                "Food recognition complete",
                primary_food=result["primary_food"],
                confidence=result["confidence_score"],
                detected_count=len(detected_foods)
            )
            
            return result
            
        except Exception as e:
            logger.error("Food recognition failed", error=str(e))
            raise
    
    async def detect_multiple_foods(
        self,
        image_url: Optional[str] = None,
        image_content: Optional[bytes] = None
    ) -> List[DetectedFood]:
        """
        Detect multiple food items in a single image.
        
        Args:
            image_url: URL of image to analyze
            image_content: Raw image bytes
            
        Returns:
            List of detected food items
        """
        try:
            # Prepare image
            if image_url:
                image = vision.Image()
                image.source.image_uri = image_url
            elif image_content:
                image = vision.Image(content=image_content)
            else:
                raise ValueError("Either image_url or image_content must be provided")
            
            # Use object localization for multiple objects
            response = self.client.object_localization(image=image)
            objects = response.localized_object_annotations
            
            detected_foods = []
            
            for obj in objects:
                if obj.score >= self.MIN_CONFIDENCE:
                    # Check if object is food-related
                    if self.is_food_related(obj.name):
                        detected_foods.append(
                            DetectedFood(
                                name=obj.name,
                                confidence=obj.score
                            )
                        )
            
            logger.info(
                "Multiple food detection complete",
                detected_count=len(detected_foods)
            )
            
            return detected_foods
            
        except Exception as e:
            logger.error("Multiple food detection failed", error=str(e))
            return []
    
    async def verify_image_quality(
        self,
        image_url: Optional[str] = None,
        image_content: Optional[bytes] = None
    ) -> Dict:
        """
        Check image quality and suitability for food recognition.
        
        Args:
            image_url: URL of image to check
            image_content: Raw image bytes
            
        Returns:
            Dictionary with quality metrics
        """
        try:
            # Prepare image
            if image_url:
                image = vision.Image()
                image.source.image_uri = image_url
            elif image_content:
                image = vision.Image(content=image_content)
            else:
                raise ValueError("Either image_url or image_content must be provided")
            
            # Get image properties
            response = self.client.image_properties(image=image)
            props = response.image_properties_annotation
            
            # Check for common issues
            quality_issues = []
            
            # Check dominant colors (blurry images often have muted colors)
            if props.dominant_colors.colors:
                avg_score = sum(c.score for c in props.dominant_colors.colors) / len(props.dominant_colors.colors)
                if avg_score < 0.1:
                    quality_issues.append("Image may be too dark or blurry")
            
            result = {
                "is_acceptable": len(quality_issues) == 0,
                "quality_issues": quality_issues,
                "dominant_colors_count": len(props.dominant_colors.colors)
            }
            
            return result
            
        except Exception as e:
            logger.error("Image quality check failed", error=str(e))
            return {"is_acceptable": True, "quality_issues": []}


# Singleton instance
_recognition_service: Optional[FoodRecognitionService] = None


def get_recognition_service() -> FoodRecognitionService:
    """Get food recognition service singleton instance."""
    global _recognition_service
    if _recognition_service is None:
        _recognition_service = FoodRecognitionService()
    return _recognition_service
