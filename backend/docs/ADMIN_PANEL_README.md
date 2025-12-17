# Admin Panel System Documentation

## Overview

Comprehensive admin panel system with role-based access control (RBAC) for managing the BIM Nutrition Backend.

## Features

✅ **Role-Based Authentication**
- Super Admin, Admin, Moderator, User roles
- Granular permission system
- Secure JWT-based authentication with shorter expiry for admins

✅ **Food Items Management**
- Full CRUD operations
- Bulk import from CSV
- Usage tracking and statistics
- Soft delete with force option

✅ **Statistics Dashboard**
- User demographics and behavior
- System health metrics
- Food database analytics
- Real-time overview stats

✅ **Audit Logging**
- Immutable audit trail
- Track all admin actions
- IP address and user agent logging
- Change tracking with before/after snapshots

## Role Hierarchy

| Role | Priority | Permissions |
|------|----------|-------------|
| **Super Admin** | 100 | Full system access, all permissions |
| **Admin** | 50 | Manage foods, templates, view analytics |
| **Moderator** | 25 | View logs, limited editing |
| **User** | 0 | Regular app user, no admin access |

## Permissions

### Food Management
- `MANAGE_FOODS` - Create and edit food items
- `VIEW_FOODS` - View food items
- `DELETE_FOODS` - Delete food items
- `BULK_IMPORT_FOODS` - Bulk import operations

### Template Management
- `MANAGE_TEMPLATES` - Create and edit diet templates
- `VIEW_TEMPLATES` - View diet templates
- `DELETE_TEMPLATES` - Delete diet templates

### User Management
- `MANAGE_USERS` - Manage user accounts
- `VIEW_USERS` - View user information
- `CHANGE_USER_ROLES` - Modify user roles

### Analytics & Logs
- `VIEW_ANALYTICS` - Access statistics dashboard
- `VIEW_LOGS` - View system logs
- `VIEW_AUDIT_LOGS` - View admin audit logs
- `EXPORT_DATA` - Export data

### System
- `MANAGE_SYSTEM` - System management
- `VIEW_SYSTEM_HEALTH` - System health metrics

## Setup Instructions

### 1. Initialize Admin System

Set the first super admin email in `.env`:

```bash
INIT_ADMIN_EMAIL=your-email@example.com
```

Run the initialization script:

```bash
cd backend
python scripts/init_admin.py
```

### 2. Admin Login

**Endpoint:** `POST /admin/auth/login`

```bash
curl -X POST http://localhost:8000/admin/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "admin@example.com",
    "password": "your-password",
    "remember_me": false
  }'
```

**Response:**
```json
{
  "access_token": "eyJ0eXAiOiJKV1QiLCJhbGc...",
  "refresh_token": "eyJ0eXAiOiJKV1QiLCJhbGc...",
  "token_type": "bearer",
  "expires_in": 1800,
  "admin": {
    "admin_id": "...",
    "email": "admin@example.com",
    "role": "super_admin",
    "permissions": ["manage_foods", "view_analytics", ...]
  }
}
```

### 3. Using Admin Endpoints

Include the access token in the Authorization header:

```bash
curl -X GET http://localhost:8000/admin/stats/overview \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

## API Endpoints

### Authentication

- `POST /admin/auth/login` - Admin login
- `POST /admin/auth/logout` - Admin logout
- `GET /admin/auth/me` - Get current admin info
- `POST /admin/auth/refresh` - Refresh access token

### Food Items Management

- `POST /admin/food-items` - Create food item
- `GET /admin/food-items` - List food items (with filters)
- `GET /admin/food-items/{food_id}` - Get food item details
- `PUT /admin/food-items/{food_id}` - Update food item
- `DELETE /admin/food-items/{food_id}` - Delete food item
- `POST /admin/food-items/bulk-import` - Bulk import from CSV

### Statistics Dashboard

- `GET /admin/stats/overview` - System overview statistics
- `GET /admin/stats/users/{user_id}` - Individual user statistics

### Audit Logs

- `GET /admin/audit-logs` - View audit logs (with filters)

## Usage Examples

### Create Food Item

```bash
curl -X POST http://localhost:8000/admin/food-items \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Brown Rice",
    "category": "grains",
    "calories": 112,
    "protein": 2.6,
    "carbs": 23.5,
    "fats": 0.9,
    "fiber": 1.8
  }'
```

### Bulk Import Foods

```bash
curl -X POST http://localhost:8000/admin/food-items/bulk-import \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -F "file=@foods.csv"
```

**CSV Format:**
```csv
name,category,calories,protein,carbs,fats,fiber
Brown Rice,grains,112,2.6,23.5,0.9,1.8
Chicken Breast,protein,165,31,0,3.6,0
Broccoli,vegetables,34,2.8,7,0.4,2.6
```

### Get Overview Statistics

```bash
curl -X GET http://localhost:8000/admin/stats/overview \
  -H "Authorization: Bearer YOUR_TOKEN"
```

**Response:**
```json
{
  "total_users": 1250,
  "new_users_today": 15,
  "new_users_week": 87,
  "new_users_month": 324,
  "active_users_7d": 456,
  "active_users_30d": 892,
  "total_diet_plans": 2340,
  "total_meals_logged": 45678,
  "total_food_images": 12345,
  "total_food_items": 5432,
  "total_templates": 25,
  "avg_meals_per_user": 36.54,
  "timestamp": "2025-11-21T01:30:00Z"
}
```

### View Audit Logs

```bash
curl -X GET "http://localhost:8000/admin/audit-logs?page=1&limit=50" \
  -H "Authorization: Bearer YOUR_TOKEN"
```

## Security Features

### Token Security
- **Access tokens**: 30-minute expiry (shorter than regular users)
- **Refresh tokens**: 1-day expiry
- **Token type**: Marked as "admin" to prevent regular tokens being used for admin access

### Audit Trail
- All admin actions logged immutably
- IP address and user agent tracking
- Before/after change tracking
- Cannot be modified or deleted by admins

### Permission Checks
- Every endpoint protected by permission requirements
- Role hierarchy enforced
- Failed access attempts logged

## Database Collections

### `admins`
Stores admin user information and roles

```json
{
  "admin_id": "uuid",
  "user_id": "user_uuid",
  "email": "admin@example.com",
  "full_name": "Admin Name",
  "role": "super_admin",
  "permissions": ["manage_foods", "view_analytics", ...],
  "is_active": true,
  "created_at": "timestamp",
  "created_by": "admin_id or system",
  "last_login": "timestamp",
  "login_count": 42
}
```

### `admin_audit_logs`
Immutable audit trail of all admin actions

```json
{
  "log_id": "uuid",
  "admin_id": "admin_uuid",
  "admin_email": "admin@example.com",
  "action": "create_food",
  "resource_type": "food_item",
  "resource_id": "food_uuid",
  "changes": {"old": {...}, "new": {...}},
  "description": "Created food item: Brown Rice",
  "ip_address": "192.168.1.1",
  "user_agent": "Mozilla/5.0...",
  "timestamp": "2025-11-21T01:30:00Z",
  "metadata": {}
}
```

## Extending the System

### Adding New Permissions

1. Add to `Permission` enum in `models/admin_models.py`:
```python
class Permission(str, Enum):
    YOUR_NEW_PERMISSION = "your_new_permission"
```

2. Add to role definitions in `config/admin_config.py`:
```python
AdminRole.ADMIN: RoleDefinition(
    permissions=[
        # ...existing permissions
        Permission.YOUR_NEW_PERMISSION,
    ]
)
```

### Creating Protected Endpoints

```python
from fastapi import APIRouter, Depends
from utils.admin_auth import require_permission
from models.admin_models import Permission

router = APIRouter()

@router.get("/my-endpoint")
async def my_endpoint(
    admin = Depends(require_permission(Permission.YOUR_PERMISSION))
):
    # Your endpoint logic
    return {"message": "Success"}
```

### Logging Admin Actions

```python
from services.admin_service import admin_service
from models.admin_models import AdminAction, ResourceType

await admin_service.log_action(
    admin_id=admin.admin_id,
    action=AdminAction.YOUR_ACTION,
    resource_type=ResourceType.YOUR_RESOURCE,
    resource_id=resource_id,
    changes={"old": old_data, "new": new_data},
    description="Description of action"
)
```

## Troubleshooting

### Admin Cannot Login
- Verify user exists in users collection
- Check admin record exists: `db.collection("admins").where("email", "==", email).get()`
- Verify `is_active` is `true`
- Check Firebase Authentication is working

### Permission Denied Errors
- Verify admin role has required permission in `config/admin_config.py`
- Check JWT token contains correct role and permissions
- Ensure token hasn't expired (30 minutes for admin tokens)

### Audit Logs Not Recording
- Check admin_id is valid
- Verify Firebase connection
- Check for errors in logs
- Audit log failures don't block operations

## Best Practices

1. **Use Super Admin Sparingly** - Create admin or moderator accounts for day-to-day operations
2. **Regular Audit Reviews** - Periodically review audit logs for suspicious activity
3. **Token Management** - Always logout when done to invalidate tokens
4. **Backup Admin Users** - Have multiple super admins to prevent lockout
5. **Permission Principle** - Grant minimum necessary permissions

## Production Considerations

- Store `JWT_SECRET_KEY` securely (use secrets manager)
- Enable HTTPS for all admin endpoints
- Implement rate limiting on admin login
- Set up monitoring for failed login attempts
- Regular security audits of admin activity
- Implement 2FA for super admin accounts (future enhancement)

## Support

For issues or questions:
1. Check audit logs for error details
2. Review Firebase console for backend errors
3. Check server logs for detailed error messages
4. Contact system administrator

---

**Version:** 1.0.0  
**Last Updated:** November 21, 2025
