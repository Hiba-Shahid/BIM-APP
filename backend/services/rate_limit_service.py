"""
Rate Limiting Service

Implements rate limiting for authentication endpoints to prevent abuse
and brute force attacks. Supports email-based and IP-based rate limiting.
"""

from datetime import datetime, timedelta
from typing import Optional, Dict, Any, Tuple
from structlog import get_logger

from config import get_settings
from utils.exceptions import ValidationError, DatabaseError
from services.base_service import BaseService

logger = get_logger(__name__)
settings = get_settings()


class RateLimitService(BaseService):
    """Service for rate limiting operations."""
    
    def __init__(self):
        super().__init__()
        self.rate_limits_collection = "rate_limits"
        
        # Default rate limits
        self.login_max_attempts = 5
        self.login_window_minutes = 15
        self.password_reset_max_attempts = 3
        self.password_reset_window_minutes = 60
        self.email_verification_max_attempts = 3
        self.email_verification_window_minutes = 60
    
    def get_collection_name(self) -> str:
        """Return the Firestore collection name."""
        return "rate_limits"
    
    def get_model_class(self):
        """Return the Pydantic model class."""
        # RateLimitService doesn't use a standard model
        return None
    
    def _generate_rate_limit_key(self, limit_type: str, identifier: str) -> str:
        """Generate unique key for rate limit tracking."""
        return f"{limit_type}:{identifier}"
    
    async def check_rate_limit(
        self,
        limit_type: str,
        identifier: str,
        max_attempts: int,
        window_minutes: int
    ) -> Tuple[bool, Dict[str, Any]]:
        """
        Check if rate limit has been exceeded.
        
        Args:
            limit_type: Type of rate limit (login, password_reset, etc.)
            identifier: Email, IP, or other identifier
            max_attempts: Maximum attempts allowed
            window_minutes: Time window in minutes
            
        Returns:
            Tuple of (is_allowed, rate_limit_info)
        """
        try:
            key = self._generate_rate_limit_key(limit_type, identifier)
            now = datetime.utcnow()
            window_start = now - timedelta(minutes=window_minutes)
            
            # Get existing rate limit document
            doc_ref = self.db.collection(self.rate_limits_collection).document(key)
            doc = await self._run_async_operation(doc_ref.get)
            
            if not doc.exists:
                # No previous attempts
                return True, {
                    "attempts_remaining": max_attempts - 1,
                    "reset_at": now + timedelta(minutes=window_minutes),
                    "current_attempts": 0
                }
            
            data = doc.to_dict()
            last_window_start = data.get("window_start")
            current_attempts = data.get("attempt_count", 0)
            
            # Check if we're in a new window
            if last_window_start and last_window_start < window_start:
                # Reset counter for new window
                current_attempts = 0
            
            # Check if limit exceeded
            if current_attempts >= max_attempts:
                blocked_until = data.get("blocked_until")
                if blocked_until and blocked_until > now:
                    return False, {
                        "blocked": True,
                        "blocked_until": blocked_until,
                        "current_attempts": current_attempts,
                        "max_attempts": max_attempts
                    }
                else:
                    # Block period expired, reset
                    current_attempts = 0
            
            return True, {
                "attempts_remaining": max_attempts - current_attempts - 1,
                "reset_at": now + timedelta(minutes=window_minutes),
                "current_attempts": current_attempts
            }
            
        except Exception as e:
            logger.error(f"Error checking rate limit: {str(e)}")
            # Allow request on error to avoid blocking legitimate users
            return True, {"error": str(e)}
    
    async def record_attempt(
        self,
        limit_type: str,
        identifier: str,
        max_attempts: int,
        window_minutes: int,
        success: bool = False
    ) -> Dict[str, Any]:
        """
        Record an attempt and update rate limit counters.
        
        Args:
            limit_type: Type of rate limit
            identifier: Email, IP, or other identifier
            max_attempts: Maximum attempts allowed
            window_minutes: Time window in minutes
            success: Whether the attempt was successful
            
        Returns:
            Updated rate limit information
        """
        try:
            key = self._generate_rate_limit_key(limit_type, identifier)
            now = datetime.utcnow()
            window_start = now - timedelta(minutes=window_minutes)
            
            doc_ref = self.db.collection(self.rate_limits_collection).document(key)
            doc = await self._run_async_operation(doc_ref.get)
            
            if doc.exists:
                data = doc.to_dict()
                last_window_start = data.get("window_start")
                current_attempts = data.get("attempt_count", 0)
                
                # Reset if new window
                if last_window_start and last_window_start < window_start:
                    current_attempts = 0
            else:
                current_attempts = 0
            
            # Increment attempt count (unless successful)
            if not success:
                current_attempts += 1
            else:
                # Reset on successful attempt
                current_attempts = 0
            
            # Calculate block time if limit exceeded
            blocked_until = None
            if current_attempts >= max_attempts:
                # Progressive blocking: longer blocks for repeated violations
                block_multiplier = min(current_attempts - max_attempts + 1, 4)
                block_minutes = window_minutes * block_multiplier
                blocked_until = now + timedelta(minutes=block_minutes)
            
            # Update document
            update_data = {
                "attempt_count": current_attempts,
                "window_start": now if current_attempts <= 1 else data.get("window_start", now),
                "last_attempt": now,
                "blocked_until": blocked_until,
                "success": success
            }
            
            await self._run_async_operation(doc_ref.set, update_data, merge=True)
            
            rate_limit_info = {
                "current_attempts": current_attempts,
                "max_attempts": max_attempts,
                "attempts_remaining": max(0, max_attempts - current_attempts),
                "blocked": current_attempts >= max_attempts,
                "blocked_until": blocked_until,
                "reset_at": update_data["window_start"] + timedelta(minutes=window_minutes)
            }
            
            if current_attempts >= max_attempts:
                logger.warning(
                    "Rate limit exceeded",
                    limit_type=limit_type,
                    identifier=identifier,
                    attempts=current_attempts,
                    blocked_until=blocked_until
                )
            
            return rate_limit_info
            
        except Exception as e:
            logger.error(f"Error recording rate limit attempt: {str(e)}")
            raise DatabaseError(f"Failed to update rate limit: {str(e)}")
    
    async def reset_rate_limit(self, limit_type: str, identifier: str) -> bool:
        """
        Reset rate limit for a specific identifier.
        
        Args:
            limit_type: Type of rate limit
            identifier: Email, IP, or other identifier
            
        Returns:
            True if reset successfully
        """
        try:
            key = self._generate_rate_limit_key(limit_type, identifier)
            doc_ref = self.db.collection(self.rate_limits_collection).document(key)
            
            await self._run_async_operation(doc_ref.delete)
            
            logger.info(
                "Rate limit reset",
                limit_type=limit_type,
                identifier=identifier
            )
            
            return True
            
        except Exception as e:
            logger.error(f"Error resetting rate limit: {str(e)}")
            return False
    
    async def check_login_rate_limit(self, email: str) -> Tuple[bool, Dict[str, Any]]:
        """Check login rate limit for email."""
        return await self.check_rate_limit(
            "login", email, self.login_max_attempts, self.login_window_minutes
        )
    
    async def record_login_attempt(self, email: str, success: bool = False) -> Dict[str, Any]:
        """Record login attempt."""
        return await self.record_attempt(
            "login", email, self.login_max_attempts, self.login_window_minutes, success
        )
    
    async def check_password_reset_rate_limit(self, email: str) -> Tuple[bool, Dict[str, Any]]:
        """Check password reset rate limit for email."""
        return await self.check_rate_limit(
            "password_reset", email, 
            self.password_reset_max_attempts, 
            self.password_reset_window_minutes
        )
    
    async def record_password_reset_attempt(self, email: str) -> Dict[str, Any]:
        """Record password reset attempt."""
        return await self.record_attempt(
            "password_reset", email,
            self.password_reset_max_attempts,
            self.password_reset_window_minutes
        )
    
    async def check_email_verification_rate_limit(self, email: str) -> Tuple[bool, Dict[str, Any]]:
        """Check email verification rate limit for email."""
        return await self.check_rate_limit(
            "email_verification", email,
            self.email_verification_max_attempts,
            self.email_verification_window_minutes
        )
    
    async def record_email_verification_attempt(self, email: str) -> Dict[str, Any]:
        """Record email verification resend attempt."""
        return await self.record_attempt(
            "email_verification", email,
            self.email_verification_max_attempts,
            self.email_verification_window_minutes
        )
    
    async def cleanup_expired_limits(self) -> int:
        """
        Clean up expired rate limit entries.
        
        Returns:
            Number of entries cleaned up
        """
        try:
            now = datetime.utcnow()
            collection_ref = self.db.collection(self.rate_limits_collection)
            
            # Query entries where blocked_until has expired
            expired_query = collection_ref.where("blocked_until", "<", now)
            docs = expired_query.stream()
            
            cleanup_count = 0
            batch = self.db.batch()
            
            for doc in docs:
                data = doc.to_dict()
                
                # Check if window has also expired (double cleanup period)
                window_start = data.get("window_start")
                if window_start:
                    # Clean up entries older than 2x the longest window (2 hours)
                    cleanup_threshold = now - timedelta(hours=2)
                    if window_start < cleanup_threshold:
                        batch.delete(doc.reference)
                        cleanup_count += 1
                
                # Commit in batches
                if cleanup_count % 500 == 0 and cleanup_count > 0:
                    await self._run_async_operation(batch.commit)
                    batch = self.db.batch()
            
            # Commit remaining deletions
            if cleanup_count % 500 != 0:
                await self._run_async_operation(batch.commit)
            
            logger.info(f"Cleaned up {cleanup_count} expired rate limit entries")
            return cleanup_count
            
        except Exception as e:
            logger.error(f"Error cleaning up rate limits: {str(e)}")
            return 0
    
    async def get_rate_limit_status(
        self, 
        limit_type: str, 
        identifier: str
    ) -> Optional[Dict[str, Any]]:
        """
        Get current rate limit status for identifier.
        
        Args:
            limit_type: Type of rate limit
            identifier: Email, IP, or other identifier
            
        Returns:
            Rate limit status or None if no limits
        """
        try:
            key = self._generate_rate_limit_key(limit_type, identifier)
            doc_ref = self.db.collection(self.rate_limits_collection).document(key)
            doc = await self._run_async_operation(doc_ref.get)
            
            if not doc.exists:
                return None
            
            data = doc.to_dict()
            now = datetime.utcnow()
            
            # Check if blocked
            blocked_until = data.get("blocked_until")
            is_blocked = blocked_until and blocked_until > now
            
            return {
                "current_attempts": data.get("attempt_count", 0),
                "last_attempt": data.get("last_attempt"),
                "blocked": is_blocked,
                "blocked_until": blocked_until,
                "window_start": data.get("window_start")
            }
            
        except Exception as e:
            logger.error(f"Error getting rate limit status: {str(e)}")
            return None


# Global service instance
rate_limit_service = RateLimitService()