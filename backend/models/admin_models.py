"""
Admin Panel Models

Models for admin roles, permissions, audit logs, and admin-related operations.
"""

from __future__ import annotations

from datetime import datetime
from typing import Optional, List, Dict, Any
from pydantic import BaseModel, Field, EmailStr, ConfigDict
from enum import Enum


# ============================================
# Role and Permission Enums
# ============================================

class AdminRole(str, Enum):
    """Admin role hierarchy"""
    SUPER_ADMIN = "super_admin"
    ADMIN = "admin"
    MODERATOR = "moderator"
    USER = "user"


class Permission(str, Enum):
    """System permissions"""
    # Food management
    MANAGE_FOODS = "manage_foods"
    VIEW_FOODS = "view_foods"
    DELETE_FOODS = "delete_foods"
    BULK_IMPORT_FOODS = "bulk_import_foods"
    
    # Template management
    MANAGE_TEMPLATES = "manage_templates"
    VIEW_TEMPLATES = "view_templates"
    DELETE_TEMPLATES = "delete_templates"
    
    # User management
    MANAGE_USERS = "manage_users"
    VIEW_USERS = "view_users"
    CHANGE_USER_ROLES = "change_user_roles"
    
    # Analytics and logs
    VIEW_ANALYTICS = "view_analytics"
    VIEW_LOGS = "view_logs"
    VIEW_AUDIT_LOGS = "view_audit_logs"
    EXPORT_DATA = "export_data"
    
    # System management
    MANAGE_SYSTEM = "manage_system"
    VIEW_SYSTEM_HEALTH = "view_system_health"


class AdminAction(str, Enum):
    """Types of admin actions for audit logging"""
    # Food items
    CREATE_FOOD = "create_food"
    UPDATE_FOOD = "update_food"
    DELETE_FOOD = "delete_food"
    BULK_IMPORT_FOODS = "bulk_import_foods"
    
    # Templates
    CREATE_TEMPLATE = "create_template"
    UPDATE_TEMPLATE = "update_template"
    DELETE_TEMPLATE = "delete_template"
    
    # Users
    UPDATE_USER = "update_user"
    CHANGE_USER_ROLE = "change_user_role"
    DELETE_USER = "delete_user"
    
    # System
    LOGIN = "login"
    LOGOUT = "logout"
    EXPORT_DATA = "export_data"
    VIEW_SENSITIVE_DATA = "view_sensitive_data"


class ResourceType(str, Enum):
    """Types of resources that can be acted upon"""
    FOOD_ITEM = "food_item"
    DIET_TEMPLATE = "diet_template"
    USER = "user"
    ADMIN = "admin"
    SYSTEM = "system"


# ============================================
# Role Definition Models
# ============================================

class RoleDefinition(BaseModel):
    """Admin role definition with permissions"""
    role: AdminRole
    display_name: str
    description: str
    permissions: List[Permission]
    priority: int = Field(..., description="Higher number = more privileges")
    
    model_config = ConfigDict(from_attributes=True)


class AdminUser(BaseModel):
    """Admin user profile"""
    admin_id: str
    user_id: str
    email: EmailStr
    full_name: str
    role: AdminRole
    permissions: List[Permission]
    is_active: bool = True
    created_at: datetime
    created_by: Optional[str] = None
    last_login: Optional[datetime] = None
    login_count: int = 0
    
    model_config = ConfigDict(from_attributes=True)


# ============================================
# Audit Log Models
# ============================================

class AuditLog(BaseModel):
    """Admin action audit log entry"""
    log_id: str
    admin_id: str
    admin_email: str
    action: AdminAction
    resource_type: ResourceType
    resource_id: Optional[str] = None
    changes: Optional[Dict[str, Any]] = Field(None, description="Before/after changes")
    description: Optional[str] = None
    ip_address: Optional[str] = None
    user_agent: Optional[str] = None
    timestamp: datetime
    metadata: Optional[Dict[str, Any]] = None
    
    model_config = ConfigDict(from_attributes=True)


class AuditLogQuery(BaseModel):
    """Query parameters for audit logs"""
    admin_id: Optional[str] = None
    action: Optional[AdminAction] = None
    resource_type: Optional[ResourceType] = None
    resource_id: Optional[str] = None
    start_date: Optional[datetime] = None
    end_date: Optional[datetime] = None
    search: Optional[str] = None
    page: int = Field(1, ge=1)
    limit: int = Field(50, ge=1, le=100)


# ============================================
# Admin Authentication Models
# ============================================

class AdminLoginRequest(BaseModel):
    """Admin login request"""
    email: EmailStr
    password: str
    remember_me: bool = False


class AdminLoginResponse(BaseModel):
    """Admin login response"""
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: int
    admin: AdminUser


class AdminTokenData(BaseModel):
    """Data stored in admin JWT token"""
    user_id: str
    admin_id: str
    email: str
    role: AdminRole
    permissions: List[Permission]
    token_type: str = "admin"


# ============================================
# Statistics Models
# ============================================

class OverviewStats(BaseModel):
    """Overall system statistics"""
    total_users: int
    new_users_today: int
    new_users_week: int
    new_users_month: int
    active_users_7d: int
    active_users_30d: int
    total_diet_plans: int
    total_meals_logged: int
    total_food_images: int
    total_food_items: int
    total_templates: int
    avg_meals_per_user: float
    timestamp: datetime


class UserDemographics(BaseModel):
    """User demographic statistics"""
    by_country: Dict[str, int]
    by_diet_type: Dict[str, int]
    by_goal: Dict[str, int]
    retention_day_1: float
    retention_day_7: float
    retention_day_30: float


class FoodItemStats(BaseModel):
    """Food item usage statistics"""
    most_logged_foods: List[Dict[str, Any]]
    most_searched_foods: List[Dict[str, Any]]
    usage_by_category: Dict[str, int]
    coverage_by_country: Dict[str, int]
    pending_review_count: int
    user_contributed_count: int


class SystemHealth(BaseModel):
    """System health metrics"""
    database_size_mb: float
    storage_usage_mb: float
    api_response_time_ms: float
    error_rate_percentage: float
    ml_api_calls_today: int
    ml_api_cost_today: float
    cache_hit_rate: float
    active_connections: int


# ============================================
# Food Image Analysis Log Models
# ============================================

class MLAnalysisLog(BaseModel):
    """Food image ML analysis log entry"""
    log_id: str
    user_id: str
    image_id: str
    image_url: str
    thumbnail_url: Optional[str] = None
    ml_service_used: str
    ml_request_timestamp: datetime
    ml_response_timestamp: Optional[datetime] = None
    ml_response_raw: Optional[Dict[str, Any]] = None
    detected_foods: List[Dict[str, Any]] = Field(default_factory=list)
    selected_food: Optional[str] = None
    user_corrected: bool = False
    corrected_food_name: Optional[str] = None
    nutrition_api_called: bool = False
    calorieninjas_response: Optional[Dict[str, Any]] = None
    status: str = Field(..., description="success/failed/pending")
    error_message: Optional[str] = None
    processing_time_ms: Optional[int] = None
    cost: Optional[float] = None
    created_at: datetime
    
    model_config = ConfigDict(from_attributes=True)


class MLAccuracyMetrics(BaseModel):
    """ML prediction accuracy metrics"""
    total_predictions: int
    correct_predictions: int
    user_corrections: int
    accuracy_rate: float
    accuracy_by_category: Dict[str, float]
    confidence_distribution: Dict[str, int]
    most_accurate_foods: List[Dict[str, Any]]
    most_confused_foods: List[Dict[str, Any]]


# ============================================
# Response Models
# ============================================

class PaginatedResponse(BaseModel):
    """Generic paginated response"""
    items: List[Any]
    total: int
    page: int
    limit: int
    pages: int
    has_next: bool
    has_prev: bool


class BulkOperationResult(BaseModel):
    """Result of bulk operations"""
    total_items: int
    success_count: int
    failed_count: int
    failed_items: List[Dict[str, Any]] = Field(default_factory=list)
    processing_time_ms: int
    job_id: Optional[str] = None
