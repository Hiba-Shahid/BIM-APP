"""
User Service

Handles user management operations including registration, profile management,
and integration with Firebase Authentication and Firestore.
"""

from datetime import datetime
from typing import Optional, Dict, Any, List
# Firebase removed - using Supabase
from structlog import get_logger

from config import get_settings
from models.auth_models import RegisterRequest, UserResponse
from utils.exceptions import ValidationError, DatabaseError, AuthenticationError
from services.base_service import BaseService

logger = get_logger(__name__)
settings = get_settings()


class UserService(BaseService):
    """Service for user management operations."""
    
    def __init__(self):
        super().__init__()
        # Supabase client will be accessed directly
        pass
    
    def get_table_name(self) -> str:
        """Return the Supabase table name."""
        return "users"
    
    def get_model_class(self):
        """Return the Pydantic model class."""
        from models.user_model import UserModel
        return UserModel
    
    async def create_user(
        self, 
        registration_data: RegisterRequest,
        set_email_verified: bool = False
    ) -> Dict[str, Any]:
        """
        Create a new user in Firebase Auth and Firestore.
        
        Args:
            registration_data: User registration data
            set_email_verified: Whether to mark email as verified
            
        Returns:
            Created user information
        """
        try:
            # Create user in Firebase Auth
            user_record = await self._run_async_operation(
                auth.create_user,
                email=registration_data.email,
                password=registration_data.password,
                display_name=f"{registration_data.first_name} {registration_data.last_name}",
                email_verified=set_email_verified
            )
            
            # Create user document in Firestore
            user_doc = {
                "uid": user_record.uid,
                "email": registration_data.email,
                "first_name": registration_data.first_name,
                "last_name": registration_data.last_name,
                "display_name": f"{registration_data.first_name} {registration_data.last_name}",
                "email_verified": set_email_verified,
                "created_at": datetime.utcnow(),
                "updated_at": datetime.utcnow(),
                "last_login": None,
                "profile_completed": False,
                "terms_accepted": registration_data.terms_accepted,
                "terms_accepted_at": datetime.utcnow() if registration_data.terms_accepted else None,
                "newsletter_consent": registration_data.newsletter_consent,
                "account_status": "active"
            }
            
            # Add optional fields if provided
            if registration_data.date_of_birth:
                user_doc["date_of_birth"] = registration_data.date_of_birth
            if registration_data.phone:
                user_doc["phone"] = registration_data.phone
            
            # Save to Firestore
            doc_ref = self.db.collection(self.users_collection).document(user_record.uid)
            await self._run_async_operation(doc_ref.set, user_doc)
            
            logger.info(
                "User created successfully",
                user_id=user_record.uid,
                email=registration_data.email
            )
            
            return {
                "uid": user_record.uid,
                "email": registration_data.email,
                "display_name": user_doc["display_name"],
                "email_verified": set_email_verified,
                "created_at": user_doc["created_at"]
            }
            
        except auth.EmailAlreadyExistsError:
            logger.warning(
                "Attempted to create user with existing email",
                email=registration_data.email
            )
            raise ValidationError("Email already registered")
        except Exception as e:
            logger.error(f"Error creating user: {str(e)}")
            # Clean up if Firebase user was created but Firestore failed
            if 'user_record' in locals():
                try:
                    await self._run_async_operation(auth.delete_user, user_record.uid)
                except:
                    pass  # Ignore cleanup errors
            raise DatabaseError(f"Failed to create user: {str(e)}")
    
    
    async def get_user_by_email(self, email: str) -> Optional[Dict[str, Any]]:
        """
        Get user by email address.
        
        Args:
            email: User email address
            
        Returns:
            User data or None if not found
        """
        try:
            # Query Firestore for user by email
            users_ref = self.db.collection(self.users_collection)
            query = users_ref.where("email", "==", email).limit(1)
            docs = await self._run_async_operation(query.get)
            
            for doc in docs:
                user_data = doc.to_dict()
                user_data["id"] = doc.id
                return user_data
            
            return None
            
        except Exception as e:
            logger.error(f"Error getting user by email: {str(e)}")
            raise DatabaseError(f"Failed to get user: {str(e)}")
    
    async def get_user_by_uid(self, uid: str) -> Optional[Dict[str, Any]]:
        """
        Get user by UID.
        
        Args:
            uid: Firebase user UID
            
        Returns:
            User data or None if not found
        """
        try:
            doc_ref = self.db.collection(self.users_collection).document(uid)
            doc = await self._run_async_operation(doc_ref.get)
            
            if not doc.exists:
                return None
            
            user_data = doc.to_dict()
            user_data["id"] = doc.id
            return user_data
            
        except Exception as e:
            logger.error(f"Error getting user by UID: {str(e)}")
            raise DatabaseError(f"Failed to get user: {str(e)}")
    
    async def verify_user_email(self, uid: str) -> bool:
        """
        Mark user's email as verified.
        
        Args:
            uid: User UID
            
        Returns:
            True if successful
        """
        try:
            # Update Firebase Auth
            await self._run_async_operation(
                auth.update_user,
                uid,
                email_verified=True
            )
            
            # Update Firestore
            doc_ref = self.db.collection(self.users_collection).document(uid)
            await self._run_async_operation(
                doc_ref.update,
                {
                    "email_verified": True,
                    "email_verified_at": datetime.utcnow(),
                    "updated_at": datetime.utcnow()
                }
            )
            
            logger.info("User email verified", user_id=uid)
            return True
            
        except Exception as e:
            logger.error(f"Error verifying user email: {str(e)}")
            raise DatabaseError(f"Failed to verify email: {str(e)}")
    
    async def update_last_login(self, uid: str) -> bool:
        """
        Update user's last login timestamp.
        
        Args:
            uid: User UID
            
        Returns:
            True if successful
        """
        try:
            doc_ref = self.db.collection(self.users_collection).document(uid)
            await self._run_async_operation(
                doc_ref.update,
                {
                    "last_login": datetime.utcnow(),
                    "updated_at": datetime.utcnow()
                }
            )
            
            return True
            
        except Exception as e:
            logger.error(f"Error updating last login: {str(e)}")
            return False
    
    async def change_user_password(self, uid: str, new_password: str) -> bool:
        """
        Change user's password.
        
        Args:
            uid: User UID
            new_password: New password
            
        Returns:
            True if successful
        """
        try:
            await self._run_async_operation(
                auth.update_user,
                uid,
                password=new_password
            )
            
            # Update timestamp in Firestore
            doc_ref = self.db.collection(self.users_collection).document(uid)
            await self._run_async_operation(
                doc_ref.update,
                {
                    "password_changed_at": datetime.utcnow(),
                    "updated_at": datetime.utcnow()
                }
            )
            
            logger.info("User password changed", user_id=uid)
            return True
            
        except Exception as e:
            logger.error(f"Error changing password: {str(e)}")
            raise DatabaseError(f"Failed to change password: {str(e)}")
    
    async def update_user_profile(
        self, 
        uid: str, 
        update_data: Dict[str, Any]
    ) -> Dict[str, Any]:
        """
        Update user profile information.
        
        Args:
            uid: User UID
            update_data: Data to update
            
        Returns:
            Updated user data
        """
        try:
            # Add timestamp
            update_data["updated_at"] = datetime.utcnow()
            
            # Update Firestore document
            doc_ref = self.db.collection(self.users_collection).document(uid)
            await self._run_async_operation(doc_ref.update, update_data)
            
            # Update Firebase Auth if display name changed
            if "first_name" in update_data or "last_name" in update_data:
                user_doc = await self.get_user_by_uid(uid)
                if user_doc:
                    display_name = f"{user_doc.get('first_name', '')} {user_doc.get('last_name', '')}"
                    await self._run_async_operation(
                        auth.update_user,
                        uid,
                        display_name=display_name
                    )
            
            # Return updated user data
            return await self.get_user_by_uid(uid)
            
        except Exception as e:
            logger.error(f"Error updating user profile: {str(e)}")
            raise DatabaseError(f"Failed to update user: {str(e)}")
    
    
    async def delete_user(self, uid: str) -> bool:
        """
        Delete user from Firebase Auth and Firestore.
        
        Args:
            uid: User UID
            
        Returns:
            True if successful
        """
        try:
            # Delete from Firebase Auth
            await self._run_async_operation(auth.delete_user, uid)
            
            # Delete from Firestore
            doc_ref = self.db.collection(self.users_collection).document(uid)
            await self._run_async_operation(doc_ref.delete)
            
            logger.info("User deleted successfully", user_id=uid)
            return True
            
        except Exception as e:
            logger.error(f"Error deleting user: {str(e)}")
            raise DatabaseError(f"Failed to delete user: {str(e)}")
    
    async def search_users(
        self,
        query: str = None,
        limit: int = 50,
        offset: int = 0
    ) -> List[Dict[str, Any]]:
        """
        Search users by email or name.
        
        Args:
            query: Search query
            limit: Maximum results
            offset: Results offset
            
        Returns:
            List of user data
        """
        try:
            users_ref = self.db.collection(self.users_collection)
            
            if query:
                # Simple email search (Firestore limitations)
                query_ref = users_ref.where("email", ">=", query).where("email", "<=", query + "\uf8ff")
            else:
                query_ref = users_ref.order_by("created_at", direction="DESCENDING")
            
            # Apply pagination
            query_ref = query_ref.offset(offset).limit(limit)
            
            docs = await self._run_async_operation(query_ref.get)
            
            users = []
            for doc in docs:
                user_data = doc.to_dict()
                user_data["id"] = doc.id
                # Remove sensitive fields
                user_data.pop("password_changed_at", None)
                user_data.pop("suspension_reason", None)
                users.append(user_data)
            
            return users
            
        except Exception as e:
            logger.error(f"Error searching users: {str(e)}")
            raise DatabaseError(f"Failed to search users: {str(e)}")


# Global service instance
user_service = UserService()