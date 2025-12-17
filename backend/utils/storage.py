"""
Firebase Storage utilities for file upload and management.
"""
import os
from typing import Optional, Dict, Any, BinaryIO
from datetime import datetime, timedelta
import mimetypes
import structlog

# Firebase import removed storage as firebase_storage
from config import get_settings
from utils.exceptions import FileUploadError, ValidationError
from utils.helpers import sanitize_filename, generate_unique_id

logger = structlog.get_logger()
settings = get_settings()


class StorageManager:
    """Firebase Storage operations manager."""
    
    def __init__(self):
        self.bucket = firebase_storage.bucket(settings.firebase_storage_bucket)
    
    async def upload_file(
        self,
        file_data: BinaryIO,
        filename: str,
        content_type: str,
        folder: str = "",
        user_id: Optional[str] = None,
        metadata: Optional[Dict[str, str]] = None
    ) -> Dict[str, Any]:
        """Upload file to Firebase Storage."""
        try:
            # Sanitize filename
            safe_filename = sanitize_filename(filename)
            
            # Generate unique filename to avoid conflicts
            name_part, ext = os.path.splitext(safe_filename)
            unique_id = generate_unique_id()[:8]
            unique_filename = f"{name_part}_{unique_id}{ext}"
            
            # Construct storage path
            path_parts = []
            if folder:
                path_parts.append(folder)
            if user_id:
                path_parts.append(user_id)
            
            # Add date-based organization
            now = datetime.utcnow()
            path_parts.extend([
                str(now.year),
                f"{now.month:02d}",
                f"{now.day:02d}"
            ])
            
            storage_path = "/".join(path_parts + [unique_filename])
            
            # Create blob reference
            blob = self.bucket.blob(storage_path)
            
            # Set metadata
            blob.content_type = content_type
            if metadata:
                blob.metadata = metadata
            
            # Upload file
            blob.upload_from_file(file_data, content_type=content_type)
            
            # Make file publicly readable (optional - adjust based on requirements)
            # blob.make_public()
            
            # Get download URL with signed access
            download_url = self.get_signed_url(storage_path, expires_in_hours=24*365)  # 1 year
            
            logger.info(f"Uploaded file: {storage_path}")
            
            return {
                'storage_path': storage_path,
                'filename': unique_filename,
                'original_filename': filename,
                'download_url': download_url,
                'content_type': content_type,
                'size': blob.size if hasattr(blob, 'size') else None
            }
        
        except Exception as e:
            logger.error(f"Error uploading file: {str(e)}")
            raise FileUploadError(f"Failed to upload file: {str(e)}")
    
    def get_signed_url(
        self,
        storage_path: str,
        expires_in_hours: int = 1,
        method: str = "GET"
    ) -> str:
        """Generate signed URL for file access."""
        try:
            blob = self.bucket.blob(storage_path)
            expiration = datetime.utcnow() + timedelta(hours=expires_in_hours)
            
            url = blob.generate_signed_url(
                expiration=expiration,
                method=method
            )
            
            return url
        
        except Exception as e:
            logger.error(f"Error generating signed URL: {str(e)}")
            raise FileUploadError(f"Failed to generate signed URL: {str(e)}")
    
    async def delete_file(self, storage_path: str) -> bool:
        """Delete file from Firebase Storage."""
        try:
            blob = self.bucket.blob(storage_path)
            
            # Check if file exists
            if not blob.exists():
                logger.warning(f"File not found for deletion: {storage_path}")
                return False
            
            blob.delete()
            logger.info(f"Deleted file: {storage_path}")
            return True
        
        except Exception as e:
            logger.error(f"Error deleting file: {str(e)}")
            raise FileUploadError(f"Failed to delete file: {str(e)}")
    
    async def move_file(self, old_path: str, new_path: str) -> bool:
        """Move file to new location."""
        try:
            source_blob = self.bucket.blob(old_path)
            
            # Check if source exists
            if not source_blob.exists():
                raise FileUploadError(f"Source file not found: {old_path}")
            
            # Copy to new location
            new_blob = self.bucket.copy_blob(source_blob, self.bucket, new_path)
            
            # Delete original
            source_blob.delete()
            
            logger.info(f"Moved file from {old_path} to {new_path}")
            return True
        
        except Exception as e:
            logger.error(f"Error moving file: {str(e)}")
            raise FileUploadError(f"Failed to move file: {str(e)}")
    
    async def copy_file(self, source_path: str, dest_path: str) -> bool:
        """Copy file to new location."""
        try:
            source_blob = self.bucket.blob(source_path)
            
            # Check if source exists
            if not source_blob.exists():
                raise FileUploadError(f"Source file not found: {source_path}")
            
            # Copy to new location
            self.bucket.copy_blob(source_blob, self.bucket, dest_path)
            
            logger.info(f"Copied file from {source_path} to {dest_path}")
            return True
        
        except Exception as e:
            logger.error(f"Error copying file: {str(e)}")
            raise FileUploadError(f"Failed to copy file: {str(e)}")
    
    def get_file_metadata(self, storage_path: str) -> Optional[Dict[str, Any]]:
        """Get file metadata."""
        try:
            blob = self.bucket.blob(storage_path)
            
            if not blob.exists():
                return None
            
            # Reload to get latest metadata
            blob.reload()
            
            return {
                'name': blob.name,
                'size': blob.size,
                'content_type': blob.content_type,
                'created': blob.time_created,
                'updated': blob.updated,
                'md5_hash': blob.md5_hash,
                'metadata': blob.metadata or {}
            }
        
        except Exception as e:
            logger.error(f"Error getting file metadata: {str(e)}")
            return None
    
    async def list_files(
        self,
        prefix: str = "",
        max_results: int = 100,
        delimiter: str = None
    ) -> Dict[str, Any]:
        """List files in bucket with optional prefix filter."""
        try:
            blobs = self.bucket.list_blobs(
                prefix=prefix,
                max_results=max_results,
                delimiter=delimiter
            )
            
            files = []
            folders = []
            
            for blob in blobs:
                if blob.name.endswith('/'):
                    # This is a folder
                    folders.append({
                        'name': blob.name,
                        'path': blob.name
                    })
                else:
                    # This is a file
                    files.append({
                        'name': blob.name.split('/')[-1],
                        'path': blob.name,
                        'size': blob.size,
                        'content_type': blob.content_type,
                        'created': blob.time_created,
                        'updated': blob.updated
                    })
            
            return {
                'files': files,
                'folders': folders,
                'prefix': prefix
            }
        
        except Exception as e:
            logger.error(f"Error listing files: {str(e)}")
            return {'files': [], 'folders': [], 'prefix': prefix}


# Utility functions for common file operations

def validate_image_file(filename: str, content_type: str, file_size: int) -> bool:
    """Validate image file upload."""
    # Check file extension
    allowed_extensions = ['.jpg', '.jpeg', '.png', '.webp', '.gif']
    file_ext = os.path.splitext(filename.lower())[1]
    
    if file_ext not in allowed_extensions:
        raise ValidationError(f"Invalid file extension. Allowed: {', '.join(allowed_extensions)}")
    
    # Check content type
    allowed_content_types = ['image/jpeg', 'image/png', 'image/webp', 'image/gif']
    if content_type not in allowed_content_types:
        raise ValidationError(f"Invalid content type. Allowed: {', '.join(allowed_content_types)}")
    
    # Check file size (10MB max)
    max_size = 10 * 1024 * 1024  # 10MB
    if file_size > max_size:
        raise ValidationError(f"File size too large. Maximum: {max_size // (1024*1024)}MB")
    
    return True


def get_image_storage_path(user_id: str, image_type: str, filename: str) -> str:
    """Generate storage path for images."""
    folders = {
        'profile': 'images/profiles',
        'food': 'images/foods',
        'meal': 'images/meals',
        'progress': 'images/progress',
        'recipe': 'images/recipes'
    }
    
    folder = folders.get(image_type, 'images/misc')
    
    now = datetime.utcnow()
    date_path = f"{now.year}/{now.month:02d}/{now.day:02d}"
    
    safe_filename = sanitize_filename(filename)
    unique_id = generate_unique_id()[:8]
    name_part, ext = os.path.splitext(safe_filename)
    unique_filename = f"{name_part}_{unique_id}{ext}"
    
    return f"{folder}/{user_id}/{date_path}/{unique_filename}"


def guess_content_type(filename: str) -> str:
    """Guess content type from filename."""
    content_type, _ = mimetypes.guess_type(filename)
    return content_type or 'application/octet-stream'


# Global storage manager instance
# storage_manager = StorageManager()  # Disabled - causes Firebase init error