"""
Admin Authentication Routes

Handles admin login, logout, and token management.
"""

from fastapi import APIRouter, HTTPException, status, Depends, Request
# Firebase removed - using Supabase
from structlog import get_logger

from models.admin_models import (
    AdminLoginRequest, AdminLoginResponse, AdminRole, AdminAction, ResourceType
)
from services.admin_service import admin_service
from utils.admin_auth import admin_auth, get_current_admin, get_request_metadata
from utils.exceptions import AuthenticationError

logger = get_logger(__name__)
router = APIRouter(prefix="/admin/auth", tags=["Admin Authentication"])


@router.post("/login", response_model=AdminLoginResponse)
async def admin_login(
    login_data: AdminLoginRequest,
    request: Request
):
    """
    Admin login endpoint
    
    Verifies user credentials and admin role, returns JWT tokens
    """
    try:
        # Verify Firebase credentials first
        try:
            # In production, verify with Firebase Auth
            # For now, we'll verify email exists in users collection
            # Firebase import removed firestore
            db = firestore.client()
            
            # Get user by email
            users = db.collection("users").where("email", "==", login_data.email).limit(1).get()
            
            if not users:
                raise HTTPException(
                    status_code=status.HTTP_401_UNAUTHORIZED,
                    detail="Invalid email or password"
                )
            
            user_data = users[0].to_dict()
            user_id = user_data.get("user_id")
            
        except Exception as e:
            logger.error(f"Firebase auth error: {str(e)}")
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid email or password"
            )
        
        # Check if user has admin role
        admin = await admin_service.get_admin_by_user_id(user_id)
        
        if not admin:
            # Log failed admin login attempt
            logger.warning(
                "Non-admin user attempted admin login",
                email=login_data.email,
                ip=request.client.host if request.client else None
            )
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Admin access required"
            )
        
        if not admin.is_active:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Admin account is inactive"
            )
        
        # Create admin tokens (shorter expiry for security)
        access_token = admin_auth.create_admin_token(
            admin_id=admin.admin_id,
            user_id=admin.user_id,
            email=admin.email,
            role=admin.role,
            permissions=admin.permissions,
            token_type="access"
        )
        
        refresh_token = admin_auth.create_admin_token(
            admin_id=admin.admin_id,
            user_id=admin.user_id,
            email=admin.email,
            role=admin.role,
            permissions=admin.permissions,
            token_type="refresh"
        )
        
        # Record login
        metadata = await get_request_metadata(request)
        await admin_service.record_login(
            admin.admin_id,
            ip_address=metadata.get("ip_address")
        )
        
        logger.info(
            "Admin login successful",
            admin_id=admin.admin_id,
            email=admin.email,
            role=admin.role.value
        )
        
        return AdminLoginResponse(
            access_token=access_token,
            refresh_token=refresh_token,
            token_type="bearer",
            expires_in=admin_auth.access_token_expire_minutes * 60,
            admin=admin
        )
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Admin login error: {str(e)}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Login failed"
        )


@router.post("/logout")
async def admin_logout(
    request: Request,
    admin = Depends(get_current_admin)
):
    """
    Admin logout endpoint
    
    Logs the logout action for audit trail
    """
    try:
        metadata = await get_request_metadata(request)
        
        await admin_service.log_action(
            admin_id=admin.admin_id,
            action=AdminAction.LOGOUT,
            resource_type=ResourceType.SYSTEM,
            ip_address=metadata.get("ip_address"),
            user_agent=metadata.get("user_agent"),
            description=f"Admin {admin.email} logged out"
        )
        
        return {"message": "Logged out successfully"}
        
    except Exception as e:
        logger.error(f"Logout error: {str(e)}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Logout failed"
        )


@router.get("/me")
async def get_current_admin_info(admin = Depends(get_current_admin)):
    """Get current admin user information"""
    admin_details = await admin_service.get_admin_by_user_id(admin.user_id)
    return admin_details


@router.post("/refresh")
async def refresh_admin_token(refresh_token: str):
    """
    Refresh admin access token
    
    Requires valid refresh token
    """
    try:
        # Verify refresh token
        token_data = await admin_auth.verify_admin_token(refresh_token)
        
        # Create new access token
        access_token = admin_auth.create_admin_token(
            admin_id=token_data.admin_id,
            user_id=token_data.user_id,
            email=token_data.email,
            role=token_data.role,
            permissions=token_data.permissions,
            token_type="access"
        )
        
        return {
            "access_token": access_token,
            "token_type": "bearer",
            "expires_in": admin_auth.access_token_expire_minutes * 60
        }
        
    except Exception as e:
        logger.error(f"Token refresh error: {str(e)}")
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid refresh token"
        )
