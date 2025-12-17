"""
Admin Configuration

Role definitions and permission mappings for the admin panel.
"""

from models.admin_models import AdminRole, Permission, RoleDefinition


# Role definitions with permissions
ROLE_DEFINITIONS = {
    AdminRole.SUPER_ADMIN: RoleDefinition(
        role=AdminRole.SUPER_ADMIN,
        display_name="Super Administrator",
        description="Full system access with all permissions",
        permissions=[
            # All permissions
            Permission.MANAGE_FOODS,
            Permission.VIEW_FOODS,
            Permission.DELETE_FOODS,
            Permission.BULK_IMPORT_FOODS,
            Permission.MANAGE_TEMPLATES,
            Permission.VIEW_TEMPLATES,
            Permission.DELETE_TEMPLATES,
            Permission.MANAGE_USERS,
            Permission.VIEW_USERS,
            Permission.CHANGE_USER_ROLES,
            Permission.VIEW_ANALYTICS,
            Permission.VIEW_LOGS,
            Permission.VIEW_AUDIT_LOGS,
            Permission.EXPORT_DATA,
            Permission.MANAGE_SYSTEM,
            Permission.VIEW_SYSTEM_HEALTH,
        ],
        priority=100
    ),
    
    AdminRole.ADMIN: RoleDefinition(
        role=AdminRole.ADMIN,
        display_name="Administrator",
        description="Manage food items, templates, and view analytics",
        permissions=[
            Permission.MANAGE_FOODS,
            Permission.VIEW_FOODS,
            Permission.DELETE_FOODS,
            Permission.BULK_IMPORT_FOODS,
            Permission.MANAGE_TEMPLATES,
            Permission.VIEW_TEMPLATES,
            Permission.DELETE_TEMPLATES,
            Permission.VIEW_USERS,
            Permission.VIEW_ANALYTICS,
            Permission.VIEW_LOGS,
            Permission.EXPORT_DATA,
        ],
        priority=50
    ),
    
    AdminRole.MODERATOR: RoleDefinition(
        role=AdminRole.MODERATOR,
        display_name="Moderator",
        description="View logs and limited editing capabilities",
        permissions=[
            Permission.VIEW_FOODS,
            Permission.VIEW_TEMPLATES,
            Permission.VIEW_USERS,
            Permission.VIEW_LOGS,
        ],
        priority=25
    ),
    
    AdminRole.USER: RoleDefinition(
        role=AdminRole.USER,
        display_name="Regular User",
        description="Standard app user with no admin privileges",
        permissions=[],
        priority=0
    ),
}


def get_role_permissions(role: AdminRole) -> list[Permission]:
    """Get permissions for a given role"""
    return ROLE_DEFINITIONS[role].permissions


def has_permission(role: AdminRole, permission: Permission) -> bool:
    """Check if a role has a specific permission"""
    return permission in get_role_permissions(role)


def is_admin_role(role: AdminRole) -> bool:
    """Check if role is an admin role"""
    return role in [AdminRole.SUPER_ADMIN, AdminRole.ADMIN, AdminRole.MODERATOR]


def can_access_admin_panel(role: AdminRole) -> bool:
    """Check if role can access admin panel"""
    return is_admin_role(role)
