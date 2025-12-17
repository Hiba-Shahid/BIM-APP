"""
Supabase Authentication Middleware for FastAPI

Replaces Firebase authentication with Supabase JWT token verification.
"""

import jwt
from typing import Optional, Dict, Any
from fastapi import HTTPException, status, Depends
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from structlog import get_logger
import httpx
import os

logger = get_logger(__name__)
security = HTTPBearer()


class SupabaseAuth:
    """Supabase Authentication handler."""

    def __init__(self):
        # Get Supabase configuration from environment
        self.supabase_url = os.getenv('SUPABASE_URL', 'https://your-project-ref.supabase.co')
        self.supabase_service_role_key = os.getenv('SUPABASE_SERVICE_ROLE_KEY')
        self.supabase_jwt_secret = os.getenv('SUPABASE_JWT_SECRET')
        
        # Extract project reference from URL for JWT audience
        if 'supabase.co' in self.supabase_url:
            self.project_ref = self.supabase_url.split('//')[1].split('.')[0]
        else:
            self.project_ref = 'localhost'

    async def verify_token(self, token: str) -> Dict[str, Any]:
        """
        Verify Supabase JWT token and return user information.
        
        Args:
            token: Supabase access token
            
        Returns:
            Dict containing user information
            
        Raises:
            HTTPException: If token is invalid
        """
        try:
            # Option 1: Decode JWT directly (if you have the JWT secret)
            if self.supabase_jwt_secret:
                payload = jwt.decode(
                    token,
                    self.supabase_jwt_secret,
                    algorithms=['HS256'],
                    audience='authenticated',
                )
                
                user_info = {
                    'uid': payload.get('sub'),
                    'email': payload.get('email'),
                    'email_verified': payload.get('email_confirmed_at') is not None,
                    'provider': payload.get('app_metadata', {}).get('provider', 'email'),
                    'role': payload.get('role'),
                    'aud': payload.get('aud'),
                    'exp': payload.get('exp'),
                    'iat': payload.get('iat'),
                    'iss': payload.get('iss'),
                }
                
                logger.info("Token verified successfully", user_id=user_info['uid'])
                return user_info
            
            # Option 2: Verify with Supabase API (if no JWT secret)
            else:
                return await self._verify_with_api(token)

        except jwt.ExpiredSignatureError:
            logger.warning("Token has expired")
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Token has expired",
                headers={"WWW-Authenticate": "Bearer"},
            )
        except jwt.InvalidTokenError as e:
            logger.warning("Invalid token", error=str(e))
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid authentication token",
                headers={"WWW-Authenticate": "Bearer"},
            )
        except Exception as e:
            logger.error("Token verification error", error=str(e))
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Authentication failed",
                headers={"WWW-Authenticate": "Bearer"},
            )

    async def _verify_with_api(self, token: str) -> Dict[str, Any]:
        """
        Verify token by calling Supabase API.
        
        Args:
            token: Supabase access token
            
        Returns:
            Dict containing user information
        """
        try:
            async with httpx.AsyncClient() as client:
                response = await client.get(
                    f"{self.supabase_url}/auth/v1/user",
                    headers={
                        "Authorization": f"Bearer {token}",
                        "apikey": self.supabase_service_role_key or "",
                    },
                    timeout=10.0
                )
                
                if response.status_code == 200:
                    user_data = response.json()
                    
                    user_info = {
                        'uid': user_data.get('id'),
                        'email': user_data.get('email'),
                        'email_verified': user_data.get('email_confirmed_at') is not None,
                        'provider': user_data.get('app_metadata', {}).get('provider', 'email'),
                        'created_at': user_data.get('created_at'),
                        'last_sign_in': user_data.get('last_sign_in_at'),
                        'user_metadata': user_data.get('user_metadata', {}),
                    }
                    
                    logger.info("Token verified via API", user_id=user_info['uid'])
                    return user_info
                else:
                    raise HTTPException(
                        status_code=status.HTTP_401_UNAUTHORIZED,
                        detail="Invalid token",
                        headers={"WWW-Authenticate": "Bearer"},
                    )
                    
        except httpx.TimeoutException:
            logger.error("Supabase API timeout")
            raise HTTPException(
                status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                detail="Authentication service unavailable",
            )
        except Exception as e:
            logger.error("API verification error", error=str(e))
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Authentication failed",
                headers={"WWW-Authenticate": "Bearer"},
            )

    async def get_user_by_id(self, user_id: str) -> Optional[Dict[str, Any]]:
        """
        Get user information by ID using Supabase Admin API.
        
        Args:
            user_id: User UUID
            
        Returns:
            User information or None if not found
        """
        if not self.supabase_service_role_key:
            return None
            
        try:
            async with httpx.AsyncClient() as client:
                response = await client.get(
                    f"{self.supabase_url}/auth/v1/admin/users/{user_id}",
                    headers={
                        "Authorization": f"Bearer {self.supabase_service_role_key}",
                        "apikey": self.supabase_service_role_key,
                    },
                    timeout=10.0
                )
                
                if response.status_code == 200:
                    return response.json()
                    
        except Exception as e:
            logger.error("Error getting user by ID", user_id=user_id, error=str(e))
            
        return None


# Global auth instance
supabase_auth = SupabaseAuth()


async def verify_supabase_token(
    credentials: HTTPAuthorizationCredentials = Depends(security)
) -> Dict[str, Any]:
    """
    FastAPI dependency to verify Supabase JWT token.
    
    Replaces the old verify_supabase_token dependency.
    
    Args:
        credentials: HTTP Authorization credentials
        
    Returns:
        User information from verified token
        
    Raises:
        HTTPException: If authentication fails
    """
    if not credentials or not credentials.credentials:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Authorization header required",
            headers={"WWW-Authenticate": "Bearer"},
        )

    return await supabase_auth.verify_token(credentials.credentials)


async def get_current_user(
    credentials: HTTPAuthorizationCredentials = Depends(security)
) -> Dict[str, Any]:
    """
    Get current authenticated user information.
    
    Args:
        credentials: HTTP Authorization credentials
        
    Returns:
        Current user information
    """
    return await verify_supabase_token(credentials)


async def get_current_user_id(
    user: Dict[str, Any] = Depends(get_current_user)
) -> str:
    """
    Get current authenticated user ID.
    
    Args:
        user: Current user information
        
    Returns:
        User ID
    """
    return user.get('uid') or user.get('sub', '')


class OptionalSupabaseAuth:
    """Optional authentication for endpoints that work with or without auth."""
    
    async def __call__(
        self, 
        credentials: Optional[HTTPAuthorizationCredentials] = Depends(HTTPBearer(auto_error=False))
    ) -> Optional[Dict[str, Any]]:
        """
        Optionally verify Supabase token.
        
        Args:
            credentials: Optional HTTP Authorization credentials
            
        Returns:
            User information if token is valid, None otherwise
        """
        if not credentials or not credentials.credentials:
            return None
            
        try:
            return await supabase_auth.verify_token(credentials.credentials)
        except HTTPException:
            return None


# Global optional auth instance  
optional_supabase_auth = OptionalSupabaseAuth()


# Backward compatibility aliases (replace Firebase dependencies)
verify_supabase_token = verify_supabase_token
get_current_user_id = get_current_user_id
optional_auth = optional_supabase_auth