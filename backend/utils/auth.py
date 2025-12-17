"""
Firebase Authentication Middleware

Provides middleware for validating Firebase Auth tokens and extracting user information.
"""

import jwt
from typing import Optional, Dict, Any
from fastapi import HTTPException, status, Depends
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
# Firebase removed - using Supabase
from structlog import get_logger

from config import get_settings

logger = get_logger(__name__)
settings = get_settings()
security = HTTPBearer()


class FirebaseAuth:
    """Firebase Authentication handler."""
    
    async def verify_token(self, token: str) -> Dict[str, Any]:
        """
        Verify Firebase ID token and return decoded claims.
        
        Args:
            token: Firebase ID token
            
        Returns:
            Decoded token claims
            
        Raises:
            HTTPException: If token is invalid
        """
        try:
            # Verify the token using Firebase Admin SDK
            decoded_token = auth.verify_id_token(token)
            
            logger.info(
                "Successfully verified Firebase token",
                user_id=decoded_token.get('uid'),
                email=decoded_token.get('email')
            )
            
            return decoded_token
            
        except auth.InvalidIdTokenError as e:
            logger.warning(f"Invalid Firebase token: {str(e)}")
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid authentication token",
                headers={"WWW-Authenticate": "Bearer"}
            )
        except auth.ExpiredIdTokenError as e:
            logger.warning(f"Expired Firebase token: {str(e)}")
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Authentication token has expired",
                headers={"WWW-Authenticate": "Bearer"}
            )
        except Exception as e:
            logger.error(f"Error verifying Firebase token: {str(e)}")
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Authentication failed",
                headers={"WWW-Authenticate": "Bearer"}
            )
    
    async def get_current_user(
        self, 
        credentials: HTTPAuthorizationCredentials = Depends(security)
    ) -> Dict[str, Any]:
        """
        Get current authenticated user from token.
        
        Args:
            credentials: HTTP authorization credentials
            
        Returns:
            User information from token claims
        """
        token = credentials.credentials
        return await self.verify_token(token)


# Global auth instance
firebase_auth = FirebaseAuth()


async def verify_supabase_token(
    credentials: HTTPAuthorizationCredentials = Depends(security)
) -> Dict[str, Any]:
    """
    Verify Firebase token and return user claims.
    FastAPI dependency for authentication.
    """
    return await firebase_auth.get_current_user(credentials)


async def get_current_user(
    credentials: HTTPAuthorizationCredentials = Depends(security)
) -> Dict[str, Any]:
    """
    Dependency to get current authenticated user.
    
    Usage:
        @app.get("/protected")
        async def protected_route(user: dict = Depends(get_current_user)):
            return {"user_id": user["uid"]}
    """
    return await firebase_auth.get_current_user(credentials)


async def get_current_user_id(
    user: Dict[str, Any] = Depends(get_current_user)
) -> str:
    """
    Dependency to get current user ID only.
    
    Usage:
        @app.get("/profile")
        async def get_profile(user_id: str = Depends(get_current_user_id)):
            return await profile_service.get_user_profile(user_id)
    """
    return user["uid"]


def require_role(required_role: str):
    """
    Decorator to require specific user role.
    
    Args:
        required_role: Required role (e.g., "admin", "premium")
    
    Usage:
        @app.get("/admin")
        @require_role("admin")
        async def admin_only(user: dict = Depends(get_current_user)):
            return {"message": "Admin access granted"}
    """
    def role_checker(user: Dict[str, Any] = Depends(get_current_user)) -> Dict[str, Any]:
        user_role = user.get("role", "user")
        if user_role != required_role:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"Requires {required_role} role"
            )
        return user
    
    return role_checker


class OptionalAuth:
    """Optional authentication for endpoints that work with or without auth."""
    
    async def get_optional_user(
        self,
        credentials: Optional[HTTPAuthorizationCredentials] = Depends(
            HTTPBearer(auto_error=False)
        )
    ) -> Optional[Dict[str, Any]]:
        """
        Get user if authenticated, None if not.
        
        Usage:
            @app.get("/public")
            async def public_route(user: Optional[dict] = Depends(optional_auth.get_optional_user)):
                if user:
                    return {"message": f"Hello {user['email']}"}
                return {"message": "Hello anonymous user"}
        """
        if not credentials:
            return None
        
        try:
            return await firebase_auth.verify_token(credentials.credentials)
        except HTTPException:
            return None


# Global optional auth instance
optional_auth = OptionalAuth()