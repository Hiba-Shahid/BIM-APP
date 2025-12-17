"""
Firebase Storage Service

Handles image upload, storage, and management using Firebase Storage.
"""

import os
import uuid
from datetime import datetime, timedelta
from typing import Optional, Tuple
from io import BytesIO
from PIL import Image
# Firebase removed - using Supabase
# Firebase import removed storage
from structlog import get_logger

from config.settings import get_settings

logger = get_logger(__name__)
settings = get_settings()


class FirebaseStorageService:
    """Service for managing Firebase Storage operations."""
    
    # Storage paths
    ORIGINAL_FOLDER = "food_images/original"
    PROCESSED_FOLDER = "food_images/processed"
    THUMBNAILS_FOLDER = "food_images/thumbnails"
    
    # Image constraints
    MAX_FILE_SIZE_MB = 10
    MAX_FILE_SIZE_BYTES = MAX_FILE_SIZE_MB * 1024 * 1024
    ALLOWED_FORMATS = {"jpg", "jpeg", "png"}
    THUMBNAIL_SIZE = (300, 300)
    COMPRESSION_THRESHOLD_MB = 2
    COMPRESSION_THRESHOLD_BYTES = COMPRESSION_THRESHOLD_MB * 1024 * 1024
    
    def __init__(self):
        """Initialize Firebase Storage service."""
        try:
            self.bucket = storage.bucket()
            logger.info("Firebase Storage service initialized", bucket=self.bucket.name)
        except Exception as e:
            logger.error("Failed to initialize Firebase Storage", error=str(e))
            raise
    
    def validate_image(self, file_content: bytes, filename: str) -> Tuple[bool, Optional[str]]:
        """
        Validate image file.
        
        Args:
            file_content: Image file content
            filename: Original filename
            
        Returns:
            Tuple of (is_valid, error_message)
        """
        # Check file size
        if len(file_content) > self.MAX_FILE_SIZE_BYTES:
            return False, f"File size exceeds {self.MAX_FILE_SIZE_MB}MB limit"
        
        # Check file format
        file_ext = filename.lower().split('.')[-1]
        if file_ext not in self.ALLOWED_FORMATS:
            return False, f"Invalid file format. Allowed: {', '.join(self.ALLOWED_FORMATS)}"
        
        # Validate image can be opened
        try:
            image = Image.open(BytesIO(file_content))
            image.verify()
            return True, None
        except Exception as e:
            return False, f"Invalid image file: {str(e)}"
    
    def compress_image(self, file_content: bytes, format: str = "JPEG") -> bytes:
        """
        Compress image if larger than threshold.
        
        Args:
            file_content: Original image content
            format: Output format (JPEG, PNG)
            
        Returns:
            Compressed image content
        """
        try:
            if len(file_content) <= self.COMPRESSION_THRESHOLD_BYTES:
                return file_content
            
            image = Image.open(BytesIO(file_content))
            
            # Convert RGBA to RGB for JPEG
            if format.upper() == "JPEG" and image.mode in ("RGBA", "P"):
                rgb_image = Image.new("RGB", image.size, (255, 255, 255))
                rgb_image.paste(image, mask=image.split()[3] if image.mode == "RGBA" else None)
                image = rgb_image
            
            # Compress image
            output = BytesIO()
            quality = 85  # Good balance between quality and size
            image.save(output, format=format, quality=quality, optimize=True)
            compressed_content = output.getvalue()
            
            logger.info(
                "Image compressed",
                original_size=len(file_content),
                compressed_size=len(compressed_content),
                reduction_percent=round((1 - len(compressed_content) / len(file_content)) * 100, 2)
            )
            
            return compressed_content
        except Exception as e:
            logger.error("Image compression failed", error=str(e))
            return file_content  # Return original if compression fails
    
    def create_thumbnail(self, file_content: bytes) -> bytes:
        """
        Create thumbnail from image.
        
        Args:
            file_content: Original image content
            
        Returns:
            Thumbnail image content
        """
        try:
            image = Image.open(BytesIO(file_content))
            
            # Convert RGBA to RGB
            if image.mode in ("RGBA", "P"):
                rgb_image = Image.new("RGB", image.size, (255, 255, 255))
                if image.mode == "RGBA":
                    rgb_image.paste(image, mask=image.split()[3])
                else:
                    rgb_image.paste(image)
                image = rgb_image
            
            # Create thumbnail
            image.thumbnail(self.THUMBNAIL_SIZE, Image.Resampling.LANCZOS)
            
            # Save to bytes
            output = BytesIO()
            image.save(output, format="JPEG", quality=80, optimize=True)
            
            return output.getvalue()
        except Exception as e:
            logger.error("Thumbnail creation failed", error=str(e))
            raise
    
    def generate_storage_path(self, user_id: str, filename: str, folder: str) -> str:
        """
        Generate unique storage path for image.
        
        Args:
            user_id: User identifier
            filename: Original filename
            folder: Storage folder
            
        Returns:
            Storage path
        """
        timestamp = datetime.utcnow().strftime("%Y%m%d_%H%M%S")
        unique_id = str(uuid.uuid4())[:8]
        file_ext = filename.lower().split('.')[-1]
        
        new_filename = f"{timestamp}_{unique_id}.{file_ext}"
        return f"{folder}/{user_id}/{new_filename}"
    
    async def upload_image(
        self,
        file_content: bytes,
        filename: str,
        user_id: str,
        content_type: str = "image/jpeg"
    ) -> Tuple[str, str, str, dict]:
        """
        Upload image to Firebase Storage.
        
        Args:
            file_content: Image file content
            filename: Original filename
            user_id: User identifier
            content_type: MIME type
            
        Returns:
            Tuple of (original_url, processed_url, thumbnail_url, metadata)
        """
        try:
            # Validate image
            is_valid, error_msg = self.validate_image(file_content, filename)
            if not is_valid:
                raise ValueError(error_msg)
            
            # Get image dimensions
            image = Image.open(BytesIO(file_content))
            dimensions = {"width": image.width, "height": image.height}
            
            # Generate storage paths
            original_path = self.generate_storage_path(user_id, filename, self.ORIGINAL_FOLDER)
            processed_path = self.generate_storage_path(user_id, filename, self.PROCESSED_FOLDER)
            thumbnail_path = self.generate_storage_path(user_id, filename, self.THUMBNAILS_FOLDER)
            
            # Upload original
            original_blob = self.bucket.blob(original_path)
            original_blob.upload_from_string(file_content, content_type=content_type)
            original_blob.make_public()
            original_url = original_blob.public_url
            
            # Compress and upload processed version
            processed_content = self.compress_image(file_content)
            processed_blob = self.bucket.blob(processed_path)
            processed_blob.upload_from_string(processed_content, content_type=content_type)
            processed_blob.make_public()
            processed_url = processed_blob.public_url
            
            # Create and upload thumbnail
            thumbnail_content = self.create_thumbnail(file_content)
            thumbnail_blob = self.bucket.blob(thumbnail_path)
            thumbnail_blob.upload_from_string(thumbnail_content, content_type="image/jpeg")
            thumbnail_blob.make_public()
            thumbnail_url = thumbnail_blob.public_url
            
            metadata = {
                "original_path": original_path,
                "processed_path": processed_path,
                "thumbnail_path": thumbnail_path,
                "file_size": len(file_content),
                "dimensions": dimensions,
                "format": filename.split('.')[-1].lower()
            }
            
            logger.info(
                "Image uploaded successfully",
                user_id=user_id,
                original_path=original_path,
                file_size=len(file_content)
            )
            
            return original_url, processed_url, thumbnail_url, metadata
            
        except Exception as e:
            logger.error("Image upload failed", error=str(e), user_id=user_id)
            raise
    
    async def delete_image(self, image_id: str, user_id: str, storage_paths: list) -> bool:
        """
        Delete image from Firebase Storage.
        
        Args:
            image_id: Image identifier
            user_id: User identifier
            storage_paths: List of storage paths to delete
            
        Returns:
            True if successful
        """
        try:
            for path in storage_paths:
                blob = self.bucket.blob(path)
                if blob.exists():
                    blob.delete()
                    logger.info("Deleted blob", path=path)
            
            logger.info("Image deleted successfully", image_id=image_id, user_id=user_id)
            return True
            
        except Exception as e:
            logger.error("Image deletion failed", error=str(e), image_id=image_id)
            return False
    
    def get_signed_url(self, storage_path: str, expiration_minutes: int = 60) -> str:
        """
        Generate signed URL for private image access.
        
        Args:
            storage_path: Storage path
            expiration_minutes: URL expiration time in minutes
            
        Returns:
            Signed URL
        """
        try:
            blob = self.bucket.blob(storage_path)
            url = blob.generate_signed_url(
                expiration=timedelta(minutes=expiration_minutes),
                method="GET"
            )
            return url
        except Exception as e:
            logger.error("Failed to generate signed URL", error=str(e), path=storage_path)
            raise


# Singleton instance
_storage_service: Optional[FirebaseStorageService] = None


def get_storage_service() -> FirebaseStorageService:
    """Get Firebase Storage service singleton instance."""
    global _storage_service
    if _storage_service is None:
        _storage_service = FirebaseStorageService()
    return _storage_service
