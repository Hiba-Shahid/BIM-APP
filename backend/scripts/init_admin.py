#!/usr/bin/env python3
"""
Admin Initialization Script

Creates the first super admin user from environment variable.
Run this once to set up the admin system.

Usage:
    python scripts/init_admin.py
    
Or set INIT_ADMIN_EMAIL in .env file
"""

import sys
import os
import asyncio
from pathlib import Path

# Add backend to path
backend_path = Path(__file__).parent.parent
sys.path.insert(0, str(backend_path))

from firebase_admin import auth, firestore
from config import get_settings
from config.firebase_config import initialize_firebase
from services.admin_service import admin_service
from models.admin_models import AdminRole

settings = get_settings()


async def create_super_admin():
    """Create the first super admin user"""
    try:
        # Initialize Firebase
        initialize_firebase()
        db = firestore.client()
        
        # Get admin email from environment
        admin_email = os.getenv("INIT_ADMIN_EMAIL")
        
        if not admin_email:
            print("❌ INIT_ADMIN_EMAIL not set in environment")
            print("Please set INIT_ADMIN_EMAIL in your .env file")
            return False
        
        print(f"🔍 Looking for user with email: {admin_email}")
        
        # Find user by email
        users = db.collection("users").where("email", "==", admin_email).limit(1).get()
        
        if not users:
            print(f"❌ User with email {admin_email} not found")
            print("Please register this email in the app first")
            return False
        
        user_data = users[0].to_dict()
        user_id = user_data.get("user_id")
        full_name = user_data.get("full_name", "Admin User")
        
        print(f"✅ Found user: {full_name} ({admin_email})")
        
        # Check if already admin
        existing_admin = await admin_service.get_admin_by_user_id(user_id)
        
        if existing_admin:
            print(f"⚠️  User is already an admin with role: {existing_admin.role.value}")
            
            if existing_admin.role != AdminRole.SUPER_ADMIN:
                # Upgrade to super admin
                print("⬆️  Upgrading to super_admin...")
                await admin_service.update_admin_role(
                    admin_id=existing_admin.admin_id,
                    new_role=AdminRole.SUPER_ADMIN,
                    updated_by="system"
                )
                print("✅ Upgraded to super_admin!")
            else:
                print("✅ User is already a super_admin")
            
            return True
        
        # Create super admin
        print("🔨 Creating super_admin account...")
        
        admin = await admin_service.create_admin(
            user_id=user_id,
            email=admin_email,
            full_name=full_name,
            role=AdminRole.SUPER_ADMIN,
            created_by="system"
        )
        
        print(f"✅ Super admin created successfully!")
        print(f"   Admin ID: {admin.admin_id}")
        print(f"   Email: {admin.email}")
        print(f"   Role: {admin.role.value}")
        print(f"   Permissions: {len(admin.permissions)}")
        print("\n🎉 Admin system initialized!")
        print(f"   You can now log in at /admin/auth/login with:")
        print(f"   Email: {admin_email}")
        print(f"   Password: <your account password>")
        
        return True
        
    except Exception as e:
        print(f"❌ Error creating super admin: {str(e)}")
        import traceback
        traceback.print_exc()
        return False


def main():
    """Main entry point"""
    print("=" * 60)
    print("🔐 Admin Initialization Script")
    print("=" * 60)
    print()
    
    success = asyncio.run(create_super_admin())
    
    if success:
        print("\n✅ Initialization complete!")
        return 0
    else:
        print("\n❌ Initialization failed!")
        return 1


if __name__ == "__main__":
    sys.exit(main())
