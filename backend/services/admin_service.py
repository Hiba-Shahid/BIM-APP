"""
Admin Service

Handles admin user management, role assignment, and audit logging.
"""

import uuid
from datetime import datetime
from typing import Optional, Dict, Any, List
# Firebase import removed firestore
from structlog import get_logger

from services.base_service import BaseService
from models.admin_models import (
    AdminUser, AdminRole, Permission, AuditLog, AdminAction, 
    ResourceType, AuditLogQuery
)
from config.admin_config import get_role_permissions, ROLE_DEFINITIONS
from utils.exceptions import NotFoundError, ValidationError, AuthenticationError

logger = get_logger(__name__)


class AdminService(BaseService):
    """Service for admin operations"""
    
    def __init__(self):
        super().__init__()
        self.admins_collection = "admins"
        self.audit_logs_collection = "admin_audit_logs"
    
    def get_collection_name(self) -> str:
        """Return the Firestore collection name"""
        return "admins"
    
    def get_model_class(self):
        """Return the Pydantic model class"""
        return AdminUser
    
    # ============================================
    # Admin User Management
    # ============================================
    
    async def create_admin(
        self,
        user_id: str,
        email: str,
        full_name: str,
        role: AdminRole,
        created_by: Optional[str] = None
    ) -> AdminUser:
        """Create a new admin user"""
        try:
            # Check if user already has admin
            existing = self.db.collection(self.admins_collection).where(
                "user_id", "==", user_id
            ).limit(1).get()
            
            if existing:
                raise ValidationError("User already has admin role")
            
            admin_id = str(uuid.uuid4())
            permissions = get_role_permissions(role)
            
            admin_data = {
                "admin_id": admin_id,
                "user_id": user_id,
                "email": email,
                "full_name": full_name,
                "role": role.value,
                "permissions": [p.value for p in permissions],
                "is_active": True,
                "created_at": datetime.utcnow(),
                "created_by": created_by,
                "last_login": None,
                "login_count": 0
            }
            
            self.db.collection(self.admins_collection).document(admin_id).set(admin_data)
            
            logger.info(f"Admin user created", admin_id=admin_id, role=role.value)
            
            return AdminUser(**admin_data)
            
        except Exception as e:
            logger.error(f"Error creating admin: {str(e)}")
            raise
    
    async def get_admin_by_user_id(self, user_id: str) -> Optional[AdminUser]:
        """Get admin by user ID"""
        try:
            docs = self.db.collection(self.admins_collection).where(
                "user_id", "==", user_id
            ).limit(1).get()
            
            if not docs:
                return None
            
            admin_data = docs[0].to_dict()
            admin_data["role"] = AdminRole(admin_data["role"])
            admin_data["permissions"] = [Permission(p) for p in admin_data["permissions"]]
            
            return AdminUser(**admin_data)
            
        except Exception as e:
            logger.error(f"Error getting admin: {str(e)}")
            return None
    
    async def get_admin_by_email(self, email: str) -> Optional[AdminUser]:
        """Get admin by email"""
        try:
            docs = self.db.collection(self.admins_collection).where(
                "email", "==", email
            ).limit(1).get()
            
            if not docs:
                return None
            
            admin_data = docs[0].to_dict()
            admin_data["role"] = AdminRole(admin_data["role"])
            admin_data["permissions"] = [Permission(p) for p in admin_data["permissions"]]
            
            return AdminUser(**admin_data)
            
        except Exception as e:
            logger.error(f"Error getting admin by email: {str(e)}")
            return None
    
    async def update_admin_role(
        self,
        admin_id: str,
        new_role: AdminRole,
        updated_by: str
    ) -> AdminUser:
        """Update admin role and permissions"""
        try:
            admin_ref = self.db.collection(self.admins_collection).document(admin_id)
            admin_doc = admin_ref.get()
            
            if not admin_doc.exists:
                raise NotFoundError(f"Admin not found: {admin_id}")
            
            old_data = admin_doc.to_dict()
            new_permissions = get_role_permissions(new_role)
            
            update_data = {
                "role": new_role.value,
                "permissions": [p.value for p in new_permissions],
                "updated_at": datetime.utcnow()
            }
            
            admin_ref.update(update_data)
            
            # Log role change
            await self.log_action(
                admin_id=updated_by,
                action=AdminAction.CHANGE_USER_ROLE,
                resource_type=ResourceType.ADMIN,
                resource_id=admin_id,
                changes={
                    "old_role": old_data["role"],
                    "new_role": new_role.value
                }
            )
            
            updated_data = {**old_data, **update_data}
            updated_data["role"] = AdminRole(updated_data["role"])
            updated_data["permissions"] = [Permission(p) for p in updated_data["permissions"]]
            
            return AdminUser(**updated_data)
            
        except Exception as e:
            logger.error(f"Error updating admin role: {str(e)}")
            raise
    
    async def record_login(self, admin_id: str, ip_address: Optional[str] = None):
        """Record admin login"""
        try:
            admin_ref = self.db.collection(self.admins_collection).document(admin_id)
            admin_ref.update({
                "last_login": datetime.utcnow(),
                "login_count": firestore.Increment(1)
            })
            
            # Log login action
            admin_doc = admin_ref.get()
            if admin_doc.exists:
                admin_data = admin_doc.to_dict()
                await self.log_action(
                    admin_id=admin_id,
                    action=AdminAction.LOGIN,
                    resource_type=ResourceType.SYSTEM,
                    ip_address=ip_address,
                    description=f"Admin {admin_data.get('email')} logged in"
                )
            
        except Exception as e:
            logger.error(f"Error recording login: {str(e)}")
    
    async def list_admins(
        self,
        role: Optional[AdminRole] = None,
        is_active: Optional[bool] = None,
        page: int = 1,
        limit: int = 50
    ) -> Dict[str, Any]:
        """List all admin users with pagination"""
        try:
            query = self.db.collection(self.admins_collection)
            
            if role:
                query = query.where("role", "==", role.value)
            
            if is_active is not None:
                query = query.where("is_active", "==", is_active)
            
            query = query.order_by("created_at", direction=firestore.Query.DESCENDING)
            
            # Get total count
            all_docs = query.get()
            total = len(all_docs)
            
            # Paginate
            offset = (page - 1) * limit
            paginated_docs = all_docs[offset:offset + limit]
            
            admins = []
            for doc in paginated_docs:
                admin_data = doc.to_dict()
                admin_data["role"] = AdminRole(admin_data["role"])
                admin_data["permissions"] = [Permission(p) for p in admin_data["permissions"]]
                admins.append(AdminUser(**admin_data))
            
            return {
                "admins": admins,
                "total": total,
                "page": page,
                "limit": limit,
                "pages": (total + limit - 1) // limit
            }
            
        except Exception as e:
            logger.error(f"Error listing admins: {str(e)}")
            raise
    
    # ============================================
    # Audit Logging
    # ============================================
    
    async def log_action(
        self,
        admin_id: str,
        action: AdminAction,
        resource_type: ResourceType,
        resource_id: Optional[str] = None,
        changes: Optional[Dict[str, Any]] = None,
        description: Optional[str] = None,
        ip_address: Optional[str] = None,
        user_agent: Optional[str] = None,
        metadata: Optional[Dict[str, Any]] = None
    ) -> str:
        """Log admin action for audit trail"""
        try:
            log_id = str(uuid.uuid4())
            
            # Get admin email
            admin_doc = self.db.collection(self.admins_collection).document(admin_id).get()
            admin_email = admin_doc.to_dict().get("email", "unknown") if admin_doc.exists else "unknown"
            
            log_data = {
                "log_id": log_id,
                "admin_id": admin_id,
                "admin_email": admin_email,
                "action": action.value,
                "resource_type": resource_type.value,
                "resource_id": resource_id,
                "changes": changes,
                "description": description,
                "ip_address": ip_address,
                "user_agent": user_agent,
                "timestamp": datetime.utcnow(),
                "metadata": metadata
            }
            
            self.db.collection(self.audit_logs_collection).document(log_id).set(log_data)
            
            logger.info(
                "Admin action logged",
                admin_id=admin_id,
                action=action.value,
                resource_type=resource_type.value
            )
            
            return log_id
            
        except Exception as e:
            logger.error(f"Error logging admin action: {str(e)}")
            # Don't raise - logging failures shouldn't break operations
            return ""
    
    async def get_audit_logs(
        self,
        query_params: AuditLogQuery
    ) -> Dict[str, Any]:
        """Get audit logs with filtering and pagination"""
        try:
            query = self.db.collection(self.audit_logs_collection)
            
            # Apply filters
            if query_params.admin_id:
                query = query.where("admin_id", "==", query_params.admin_id)
            
            if query_params.action:
                query = query.where("action", "==", query_params.action.value)
            
            if query_params.resource_type:
                query = query.where("resource_type", "==", query_params.resource_type.value)
            
            if query_params.resource_id:
                query = query.where("resource_id", "==", query_params.resource_id)
            
            if query_params.start_date:
                query = query.where("timestamp", ">=", query_params.start_date)
            
            if query_params.end_date:
                query = query.where("timestamp", "<=", query_params.end_date)
            
            # Order by timestamp descending
            query = query.order_by("timestamp", direction=firestore.Query.DESCENDING)
            
            # Get all matching docs
            all_docs = query.get()
            total = len(all_docs)
            
            # Paginate
            offset = (query_params.page - 1) * query_params.limit
            paginated_docs = all_docs[offset:offset + query_params.limit]
            
            logs = []
            for doc in paginated_docs:
                log_data = doc.to_dict()
                log_data["action"] = AdminAction(log_data["action"])
                log_data["resource_type"] = ResourceType(log_data["resource_type"])
                logs.append(AuditLog(**log_data))
            
            return {
                "logs": logs,
                "total": total,
                "page": query_params.page,
                "limit": query_params.limit,
                "pages": (total + query_params.limit - 1) // query_params.limit
            }
            
        except Exception as e:
            logger.error(f"Error getting audit logs: {str(e)}")
            raise


# Global service instance
admin_service = AdminService()
