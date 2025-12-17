"""
Admin Authentication and Authorization

Middleware and decorators for admin panel access control.
"""

import jwt
from datetime import datetime, timedelta
from typing import Optional, List, Callable
from functools import wraps
from fastapi import HTTPException, status, Depends, Request
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from structlog import get_logger

from config import get_settings
from config.admin_config import get_role_permissions, has_permission
from models.admin_models import AdminRole, Permission, AdminTokenData
from services.admin_service import admin_service
from utils.exceptions import AuthenticationError

logger = get_logger(__name__)
settings = get_settings()
security = HTTPBearer()


class AdminAuth:
    """Admin authentication handler"""
    
    def __init__(self):
        self.secret_key = settings.jwt_secret_key
        self.algorithm = "HS256"
        # Shorter expiry for admin tokens (30 minutes)
        self.access_token_expire_minutes = 30
        self.refresh_token_expire_days = 1
    
    def create_admin_token(
        self,
        admin_id: str,
        user_id: str,
        email: str,
        role: AdminRole,
        permissions: List[Permission],
        token_type: str = "access"
    ) -> str:
        """Create admin JWT token"""
        try:
            if token_type == "access":
                expire = datetime.utcnow() + timedelta(minutes=self.access_token_expire_minutes)
            else:
                expire = datetime.utcnow() + timedelta(days=self.refresh_token_expire_days)
            
            payload = {
                "user_id": user_id,
                "admin_id": admin_id,
                "email": email,
                "role": role.value,
                "permissions": [p.value for p in permissions],
                "token_type": "admin",
                "exp": expire,
                "iat": datetime.utcnow(),
                "sub": admin_id
            }
            
            token = jwt.encode(payload, self.secret_key, algorithm=self.algorithm)
            return token
            
        except Exception as e:
            logger.error(f"Error creating admin token: {str(e)}")
            raise
    
    async def verify_admin_token(self, token: str) -> AdminTokenData:
        """Verify admin JWT token and return token data"""
        try:
            payload = jwt.decode(
                token,
                self.secret_key,
                algorithms=[self.algorithm]
            )
            
            # Verify it's an admin token
            if payload.get("token_type") != "admin":
                raise HTTPException(
                    status_code=status.HTTP_403_FORBIDDEN,
                    detail="Not an admin token"
                )
            
            token_data = AdminTokenData(
                user_id=payload["user_id"],
                admin_id=payload["admin_id"],
                email=payload["email"],
                role=AdminRole(payload["role"]),
                permissions=[Permission(p) for p in payload["permissions"]],
                token_type=payload["token_type"]
            )
            
            # Verify admin is still active
            admin = await admin_service.get_admin_by_user_id(token_data.user_id)
            if not admin or not admin.is_active:
                raise HTTPException(
                    status_code=status.HTTP_403_FORBIDDEN,
                    detail="Admin account is inactive"
                )
            
            return token_data
            
        except jwt.ExpiredSignatureError:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Admin token has expired",
                headers={"WWW-Authenticate": "Bearer"}
            )
        except jwt.InvalidTokenError as e:
            logger.warning(f"Invalid admin token: {str(e)}")
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid admin token",
                headers={"WWW-Authenticate": "Bearer"}
            )
        except Exception as e:
            logger.error(f"Error verifying admin token: {str(e)}")
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Authentication failed",
                headers={"WWW-Authenticate": "Bearer"}
            )
    
    async def get_current_admin(
        self,
        credentials: HTTPAuthorizationCredentials = Depends(security)
    ) -> AdminTokenData:
        """FastAPI dependency to get current admin from token"""
        token = credentials.credentials
        return await self.verify_admin_token(token)
    
    def check_permission(
        self,
        admin_data: AdminTokenData,
        required_permission: Permission
    ) -> bool:
        """Check if admin has required permission"""
        return required_permission in admin_data.permissions
    
    def check_role(
        self,
        admin_data: AdminTokenData,
        required_role: AdminRole
    ) -> bool:
        """Check if admin has required role or higher"""
        role_hierarchy = {
            AdminRole.USER: 0,
            AdminRole.MODERATOR: 25,
            AdminRole.ADMIN: 50,
            AdminRole.SUPER_ADMIN: 100
        }
        
        admin_level = role_hierarchy.get(admin_data.role, 0)
        required_level = role_hierarchy.get(required_role, 0)
        
        return admin_level >= required_level


# Global admin auth instance
admin_auth = AdminAuth()


# ============================================
# FastAPI Dependencies
# ============================================

async def get_current_admin(
    credentials: HTTPAuthorizationCredentials = Depends(security)
) -> AdminTokenData:
    """FastAPI dependency to get current admin"""
    return await admin_auth.get_current_admin(credentials)


async def require_admin(
    admin: AdminTokenData = Depends(get_current_admin)
) -> AdminTokenData:
    """Require any admin role"""
    if admin.role == AdminRole.USER:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Admin access required"
        )
    return admin


async def require_super_admin(
    admin: AdminTokenData = Depends(get_current_admin)
) -> AdminTokenData:
    """Require super admin role"""
    if admin.role != AdminRole.SUPER_ADMIN:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Super admin access required"
        )
    return admin


def require_permission(permission: Permission):
    """Dependency factory to require specific permission"""
    async def permission_checker(
        admin: AdminTokenData = Depends(get_current_admin)
    ) -> AdminTokenData:
        if not admin_auth.check_permission(admin, permission):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"Permission required: {permission.value}"
            )
        return admin
    
    return permission_checker


def require_any_permission(*permissions: Permission):
    """Dependency factory to require any of the listed permissions"""
    async def permission_checker(
        admin: AdminTokenData = Depends(get_current_admin)
    ) -> AdminTokenData:
        has_any = any(
            admin_auth.check_permission(admin, perm)
            for perm in permissions
        )
        if not has_any:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"One of these permissions required: {[p.value for p in permissions]}"
            )
        return admin
    
    return permission_checker


async def get_request_metadata(request: Request) -> dict:
    """Extract request metadata for logging"""
    return {
        "ip_address": request.client.host if request.client else None,
        "user_agent": request.headers.get("user-agent"),
        "method": request.method,
        "path": request.url.path
    }
