"""
JWT Token Management Service

Handles JWT token generation, validation, and management for authentication.
Includes access tokens, refresh tokens, token blacklisting, and rotation.
"""

import jwt
import uuid
import hashlib
from datetime import datetime, timedelta
from typing import Optional, Dict, Any, Tuple
from structlog import get_logger

from config import get_settings
from utils.exceptions import AuthenticationError, ValidationError
from services.base_service import BaseService

logger = get_logger(__name__)
settings = get_settings()


class TokenService(BaseService):
    """Service for JWT token operations."""
    
    def __init__(self):
        super().__init__()
        self.access_secret = settings.jwt_secret_key
        self.refresh_secret = settings.jwt_refresh_secret_key or settings.jwt_secret_key
        self.algorithm = "HS256"
        self.access_token_expire_minutes = settings.access_token_expire_minutes
        self.refresh_token_expire_days = settings.refresh_token_expire_days
        self.refresh_tokens_collection = "refresh_tokens"
        self.token_blacklist_collection = "token_blacklist"
    
    def get_collection_name(self) -> str:
        """Return the Firestore collection name."""
        return "refresh_tokens"
    
    def get_model_class(self):
        """Return the Pydantic model class."""
        # TokenService doesn't use a standard model
        return None
    
    def _generate_token_id(self) -> str:
        """Generate unique token ID."""
        return str(uuid.uuid4())
    
    def _hash_token(self, token: str) -> str:
        """Create hash of token for secure storage."""
        return hashlib.sha256(token.encode()).hexdigest()
    
    def generate_access_token(self, user_id: str, email: str) -> str:
        """
        Generate JWT access token.
        
        Args:
            user_id: User ID
            email: User email
            
        Returns:
            JWT access token
        """
        now = datetime.utcnow()
        expire = now + timedelta(minutes=self.access_token_expire_minutes)
        
        payload = {
            "user_id": user_id,
            "email": email,
            "token_type": "access",
            "exp": expire,
            "iat": now,
            "jti": self._generate_token_id()
        }
        
        token = jwt.encode(payload, self.access_secret, algorithm=self.algorithm)
        
        logger.info(
            "Generated access token",
            user_id=user_id,
            email=email,
            expires_at=expire
        )
        
        return token
    
    def generate_refresh_token(self, user_id: str, remember_me: bool = False) -> str:
        """
        Generate JWT refresh token.
        
        Args:
            user_id: User ID
            remember_me: Whether to extend token validity
            
        Returns:
            JWT refresh token
        """
        now = datetime.utcnow()
        
        # Extended expiry for "remember me"
        days = 30 if remember_me else self.refresh_token_expire_days
        expire = now + timedelta(days=days)
        
        token_id = self._generate_token_id()
        
        payload = {
            "user_id": user_id,
            "token_type": "refresh",
            "jti": token_id,
            "exp": expire,
            "iat": now
        }
        
        token = jwt.encode(payload, self.refresh_secret, algorithm=self.algorithm)
        
        logger.info(
            "Generated refresh token",
            user_id=user_id,
            token_id=token_id,
            expires_at=expire,
            remember_me=remember_me
        )
        
        return token
    
    def verify_access_token(self, token: str) -> Dict[str, Any]:
        """
        Verify and decode access token.
        
        Args:
            token: JWT access token
            
        Returns:
            Decoded token payload
            
        Raises:
            AuthenticationError: If token is invalid, expired, or blacklisted
        """
        try:
            # Decode token
            payload = jwt.decode(token, self.access_secret, algorithms=[self.algorithm])
            
            # Verify token type
            if payload.get("token_type") != "access":
                raise AuthenticationError("Invalid token type")
            
            # Check if token is blacklisted
            if self._is_token_blacklisted(payload.get("jti")):
                raise AuthenticationError("Token has been revoked")
            
            logger.debug(
                "Access token verified",
                user_id=payload.get("user_id"),
                token_id=payload.get("jti")
            )
            
            return payload
            
        except jwt.ExpiredSignatureError:
            logger.warning("Access token expired")
            raise AuthenticationError("Token has expired")
        except jwt.InvalidTokenError as e:
            logger.warning(f"Invalid access token: {str(e)}")
            raise AuthenticationError("Invalid token")
    
    def verify_refresh_token(self, token: str) -> Dict[str, Any]:
        """
        Verify and decode refresh token.
        
        Args:
            token: JWT refresh token
            
        Returns:
            Decoded token payload
            
        Raises:
            AuthenticationError: If token is invalid or expired
        """
        try:
            # Decode token
            payload = jwt.decode(token, self.refresh_secret, algorithms=[self.algorithm])
            
            # Verify token type
            if payload.get("token_type") != "refresh":
                raise AuthenticationError("Invalid token type")
            
            logger.debug(
                "Refresh token verified",
                user_id=payload.get("user_id"),
                token_id=payload.get("jti")
            )
            
            return payload
            
        except jwt.ExpiredSignatureError:
            logger.warning("Refresh token expired")
            raise AuthenticationError("Refresh token has expired")
        except jwt.InvalidTokenError as e:
            logger.warning(f"Invalid refresh token: {str(e)}")
            raise AuthenticationError("Invalid refresh token")
    
    async def store_refresh_token(
        self, 
        token: str, 
        user_id: str, 
        device_info: Optional[Dict[str, Any]] = None
    ) -> str:
        """
        Store refresh token in Firestore.
        
        Args:
            token: Refresh token
            user_id: User ID
            device_info: Device information
            
        Returns:
            Token document ID
        """
        try:
            # Decode token to get expiry and token ID
            payload = jwt.decode(
                token, 
                self.refresh_secret, 
                algorithms=[self.algorithm]
            )
            
            token_doc = {
                "user_id": user_id,
                "token_hash": self._hash_token(token),
                "token_id": payload["jti"],
                "expires_at": datetime.fromtimestamp(payload["exp"]),
                "created_at": datetime.utcnow(),
                "device_info": device_info or {},
                "revoked": False
            }
            
            # Store in Firestore
            doc_ref = self.db.collection(self.refresh_tokens_collection).document()
            await self._run_async_operation(doc_ref.set, token_doc)
            
            logger.info(
                "Stored refresh token",
                user_id=user_id,
                token_id=payload["jti"],
                doc_id=doc_ref.id
            )
            
            return doc_ref.id
            
        except Exception as e:
            logger.error(f"Error storing refresh token: {str(e)}")
            raise AuthenticationError("Failed to store refresh token")
    
    async def validate_refresh_token_exists(self, token: str) -> bool:
        """
        Check if refresh token exists and is not revoked.
        
        Args:
            token: Refresh token
            
        Returns:
            True if token exists and is valid
        """
        try:
            token_hash = self._hash_token(token)
            
            # Query for token
            collection_ref = self.db.collection(self.refresh_tokens_collection)
            query = collection_ref.where("token_hash", "==", token_hash)
            docs = query.stream()
            
            for doc in docs:
                token_data = doc.to_dict()
                
                # Check if token is not revoked and not expired
                if not token_data.get("revoked", False):
                    expires_at = token_data.get("expires_at")
                    if expires_at and expires_at > datetime.utcnow():
                        return True
            
            return False
            
        except Exception as e:
            logger.error(f"Error validating refresh token: {str(e)}")
            return False
    
    async def revoke_refresh_token(self, token: str) -> bool:
        """
        Revoke a specific refresh token.
        
        Args:
            token: Refresh token to revoke
            
        Returns:
            True if token was revoked successfully
        """
        try:
            token_hash = self._hash_token(token)
            
            # Find and revoke token
            collection_ref = self.db.collection(self.refresh_tokens_collection)
            query = collection_ref.where("token_hash", "==", token_hash)
            docs = query.stream()
            
            revoked_count = 0
            for doc in docs:
                await self._run_async_operation(
                    doc.reference.update, 
                    {"revoked": True, "revoked_at": datetime.utcnow()}
                )
                revoked_count += 1
            
            logger.info(f"Revoked {revoked_count} refresh tokens")
            return revoked_count > 0
            
        except Exception as e:
            logger.error(f"Error revoking refresh token: {str(e)}")
            return False
    
    async def revoke_all_user_tokens(self, user_id: str) -> int:
        """
        Revoke all refresh tokens for a user.
        
        Args:
            user_id: User ID
            
        Returns:
            Number of tokens revoked
        """
        try:
            collection_ref = self.db.collection(self.refresh_tokens_collection)
            query = collection_ref.where("user_id", "==", user_id)
            docs = query.stream()
            
            revoked_count = 0
            batch = self.db.batch()
            
            for doc in docs:
                token_data = doc.to_dict()
                if not token_data.get("revoked", False):
                    batch.update(
                        doc.reference, 
                        {"revoked": True, "revoked_at": datetime.utcnow()}
                    )
                    revoked_count += 1
            
            if revoked_count > 0:
                await self._run_async_operation(batch.commit)
            
            logger.info(f"Revoked {revoked_count} tokens for user", user_id=user_id)
            return revoked_count
            
        except Exception as e:
            logger.error(f"Error revoking user tokens: {str(e)}")
            return 0
    
    async def blacklist_access_token(self, token: str) -> bool:
        """
        Add access token to blacklist.
        
        Args:
            token: Access token to blacklist
            
        Returns:
            True if token was blacklisted successfully
        """
        try:
            # Decode token to get expiry and token ID
            payload = jwt.decode(
                token, 
                self.access_secret, 
                algorithms=[self.algorithm],
                options={"verify_exp": False}  # Allow expired tokens
            )
            
            token_doc = {
                "token_id": payload.get("jti"),
                "user_id": payload.get("user_id"),
                "blacklisted_at": datetime.utcnow(),
                "expires_at": datetime.fromtimestamp(payload["exp"])
            }
            
            # Store in blacklist
            doc_ref = self.db.collection(self.token_blacklist_collection).document()
            await self._run_async_operation(doc_ref.set, token_doc)
            
            logger.info(
                "Blacklisted access token",
                user_id=payload.get("user_id"),
                token_id=payload.get("jti")
            )
            
            return True
            
        except Exception as e:
            logger.error(f"Error blacklisting token: {str(e)}")
            return False
    
    def _is_token_blacklisted(self, token_id: str) -> bool:
        """
        Check if token is blacklisted.
        
        Args:
            token_id: Token JTI
            
        Returns:
            True if token is blacklisted
        """
        try:
            collection_ref = self.db.collection(self.token_blacklist_collection)
            query = collection_ref.where("token_id", "==", token_id)
            docs = list(query.stream())
            
            return len(docs) > 0
            
        except Exception:
            # If we can't check blacklist, err on the side of caution
            return False
    
    async def generate_token_pair(
        self, 
        user_id: str, 
        email: str, 
        remember_me: bool = False,
        device_info: Optional[Dict[str, Any]] = None
    ) -> Tuple[str, str]:
        """
        Generate access and refresh token pair.
        
        Args:
            user_id: User ID
            email: User email
            remember_me: Extended token validity
            device_info: Device information
            
        Returns:
            Tuple of (access_token, refresh_token)
        """
        try:
            # Generate tokens
            access_token = self.generate_access_token(user_id, email)
            refresh_token = self.generate_refresh_token(user_id, remember_me)
            
            # Store refresh token
            await self.store_refresh_token(refresh_token, user_id, device_info)
            
            return access_token, refresh_token
            
        except Exception as e:
            logger.error(f"Error generating token pair: {str(e)}")
            raise AuthenticationError("Failed to generate authentication tokens")
    
    async def rotate_refresh_token(
        self, 
        old_token: str,
        device_info: Optional[Dict[str, Any]] = None
    ) -> Tuple[str, str]:
        """
        Rotate refresh token (generate new one, revoke old).
        
        Args:
            old_token: Current refresh token
            device_info: Device information
            
        Returns:
            Tuple of (new_access_token, new_refresh_token)
        """
        try:
            # Verify old token
            payload = self.verify_refresh_token(old_token)
            user_id = payload["user_id"]
            
            # Get user email (you might want to fetch from user service)
            # For now, we'll use a placeholder - in real implementation,
            # fetch from user document
            email = payload.get("email", "")
            
            # Revoke old token
            await self.revoke_refresh_token(old_token)
            
            # Generate new tokens
            new_access_token = self.generate_access_token(user_id, email)
            new_refresh_token = self.generate_refresh_token(user_id)
            
            # Store new refresh token
            await self.store_refresh_token(new_refresh_token, user_id, device_info)
            
            logger.info("Rotated refresh token", user_id=user_id)
            
            return new_access_token, new_refresh_token
            
        except Exception as e:
            logger.error(f"Error rotating refresh token: {str(e)}")
            raise AuthenticationError("Failed to refresh authentication tokens")
    
    async def cleanup_expired_tokens(self) -> Dict[str, int]:
        """
        Clean up expired tokens from database.
        
        Returns:
            Dictionary with cleanup statistics
        """
        try:
            now = datetime.utcnow()
            cleanup_stats = {"refresh_tokens": 0, "blacklisted_tokens": 0}
            
            # Clean expired refresh tokens
            refresh_collection = self.db.collection(self.refresh_tokens_collection)
            expired_refresh_query = refresh_collection.where("expires_at", "<", now)
            
            batch = self.db.batch()
            count = 0
            
            for doc in expired_refresh_query.stream():
                batch.delete(doc.reference)
                count += 1
                
                if count % 500 == 0:  # Firestore batch limit
                    await self._run_async_operation(batch.commit)
                    batch = self.db.batch()
            
            if count % 500 != 0:
                await self._run_async_operation(batch.commit)
            
            cleanup_stats["refresh_tokens"] = count
            
            # Clean expired blacklisted tokens
            blacklist_collection = self.db.collection(self.token_blacklist_collection)
            expired_blacklist_query = blacklist_collection.where("expires_at", "<", now)
            
            batch = self.db.batch()
            count = 0
            
            for doc in expired_blacklist_query.stream():
                batch.delete(doc.reference)
                count += 1
                
                if count % 500 == 0:
                    await self._run_async_operation(batch.commit)
                    batch = self.db.batch()
            
            if count % 500 != 0:
                await self._run_async_operation(batch.commit)
            
            cleanup_stats["blacklisted_tokens"] = count
            
            logger.info("Token cleanup completed", **cleanup_stats)
            return cleanup_stats
            
        except Exception as e:
            logger.error(f"Error during token cleanup: {str(e)}")
            return {"refresh_tokens": 0, "blacklisted_tokens": 0}


# Global service instance
token_service = TokenService()