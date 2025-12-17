"""
Profile Service

Handles user profile operations including CRUD operations,
BMI calculations, and integration with weather data.
"""

import uuid
from datetime import datetime
from typing import Optional, Dict, Any, List
# Firebase import removed firestore
from structlog import get_logger

from models.profile_model import ProfileCreateModel, ProfileUpdateModel, ProfileModel
from models.profile_requests import ProfileCreateRequest, ProfileUpdateRequest
from utils.exceptions import (
    ValidationError, NotFoundError, ConflictError, 
    DatabaseError, WeatherServiceError
)
from utils.helpers import calculate_bmi, get_bmi_category
from services.base_service import BaseService

logger = get_logger(__name__)


class ProfileService(BaseService):
    """Service for user profile operations."""
    
    def __init__(self):
        super().__init__()
        self.collection_name = "profiles"
    
    def get_collection_name(self) -> str:
        """Return the Firestore collection name."""
        return "profiles"
    
    def get_model_class(self):
        """Return the Pydantic model class."""
        from models.profile_model import ProfileModel
        return ProfileModel
    
    def _calculate_profile_metrics(self, height_cm: float, weight_kg: float) -> Dict[str, Any]:
        """Calculate BMI and related metrics."""
        bmi = calculate_bmi(weight_kg, height_cm)
        bmi_category = get_bmi_category(bmi)
        
        return {
            'bmi': round(bmi, 2),
            'bmi_category': bmi_category
        }
    
    async def profile_exists(self, user_id: str) -> bool:
        """
        Check if a profile already exists for the user.
        
        Args:
            user_id: Firebase Auth user ID
            
        Returns:
            True if profile exists, False otherwise
        """
        try:
            doc_ref = self.db.collection(self.collection_name).document(user_id)
            doc = await self._run_async_operation(doc_ref.get)
            return doc.exists
        except Exception as e:
            logger.error("Error checking profile existence", error=str(e), user_id=user_id)
            raise DatabaseError(f"Error checking profile existence: {str(e)}")
    
    async def create_user_profile(
        self, 
        user_id: str, 
        profile_data: ProfileCreateRequest
    ) -> Dict[str, Any]:
        """
        Create a new user profile.
        
        Args:
            user_id: Firebase Auth user ID
            profile_data: Profile creation data
            
        Returns:
            Created profile data
            
        Raises:
            ConflictError: If profile already exists
            ValidationError: If data validation fails
            DatabaseError: If database operation fails
        """
        try:
            # Check if profile already exists
            if await self.profile_exists(user_id):
                raise ConflictError("Profile already exists for this user")
            
            # Calculate metrics
            metrics = self._calculate_profile_metrics(
                profile_data.height_cm, 
                profile_data.weight_kg
            )
            
            # Fetch weather data based on location
            weather_data = None
            try:
                from services import weather_service
                weather_data = await weather_service.get_weather_by_location(
                    profile_data.location.latitude,
                    profile_data.location.longitude
                )
            except WeatherServiceError as e:
                logger.warning(f"Could not fetch weather data: {str(e)}")
                # Continue without weather data
            
            # Prepare profile document
            now = datetime.utcnow()
            profile_doc = {
                'user_id': user_id,
                'height_cm': profile_data.height_cm,
                'weight_kg': profile_data.weight_kg,
                'diet_type': profile_data.diet_type.value,
                'user_goals': [goal.value for goal in profile_data.user_goals],
                'active_hours': {
                    'start_time': profile_data.active_hours.start_time,
                    'end_time': profile_data.active_hours.end_time
                },
                'location': {
                    'latitude': profile_data.location.latitude,
                    'longitude': profile_data.location.longitude,
                    'city': profile_data.location.city,
                    'country': profile_data.location.country
                },
                'weather_tag': profile_data.weather_tag,
                'bmi': metrics['bmi'],
                'bmi_category': metrics['bmi_category'],
                'current_weather_key': weather_data.get('location_key') if weather_data else None,
                'created_at': now,
                'updated_at': now
            }
            
            # Save to Firestore using user_id as document ID
            doc_ref = self.db.collection(self.collection_name).document(user_id)
            await self._run_async_operation(doc_ref.set, profile_doc)
            
            logger.info(
                "Successfully created user profile",
                user_id=user_id,
                profile_id=user_id,
                bmi=metrics['bmi'],
                has_weather=weather_data is not None
            )
            
            # Return profile with ID
            profile_doc['profile_id'] = user_id
            if weather_data:
                profile_doc['current_weather'] = {
                    'temperature': weather_data['temperature'],
                    'condition': weather_data['condition'],
                    'humidity': weather_data['humidity'],
                    'cached_at': weather_data['cached_at'],
                    'expires_at': weather_data['expires_at']
                }
            
            return profile_doc
            
        except ConflictError:
            raise
        except Exception as e:
            logger.error("Error creating user profile", error=str(e), user_id=user_id)
            raise DatabaseError(f"Error creating profile: {str(e)}")
    
    async def get_user_profile(
        self, 
        user_id: str, 
        include_weather: bool = True
    ) -> Dict[str, Any]:
        """
        Retrieve user profile by user ID.
        
        Args:
            user_id: Firebase Auth user ID
            include_weather: Whether to include current weather data
            
        Returns:
            Profile data with current weather if requested
            
        Raises:
            NotFoundError: If profile doesn't exist
            DatabaseError: If database operation fails
        """
        try:
            doc_ref = self.db.collection(self.collection_name).document(user_id)
            doc = await self._run_async_operation(doc_ref.get)
            
            if not doc.exists:
                raise NotFoundError("Profile not found")
            
            profile_data = doc.to_dict()
            profile_data['profile_id'] = doc.id
            
            # Include current weather data if requested
            if include_weather and profile_data.get('location'):
                try:
                    from services import weather_service
                    location = profile_data['location']
                    weather_data = await weather_service.get_weather_by_location(
                        location['latitude'],
                        location['longitude']
                    )
                    
                    profile_data['current_weather'] = {
                        'temperature': weather_data['temperature'],
                        'condition': weather_data['condition'],
                        'humidity': weather_data['humidity'],
                        'cached_at': weather_data['cached_at'],
                        'expires_at': weather_data['expires_at']
                    }
                    
                    # Update weather cache key if it changed
                    if weather_data['location_key'] != profile_data.get('current_weather_key'):
                        await self._run_async_operation(
                            doc_ref.update,
                            {'current_weather_key': weather_data['location_key']}
                        )
                        
                except WeatherServiceError as e:
                    logger.warning(
                        f"Could not fetch current weather: {str(e)}",
                        user_id=user_id
                    )
                    # Continue without weather data
            
            logger.info("Successfully retrieved user profile", user_id=user_id)
            return profile_data
            
        except NotFoundError:
            raise
        except Exception as e:
            logger.error("Error retrieving user profile", error=str(e), user_id=user_id)
            raise DatabaseError(f"Error retrieving profile: {str(e)}")
    
    async def update_user_profile(
        self, 
        user_id: str, 
        updates: ProfileUpdateRequest
    ) -> Dict[str, Any]:
        """
        Update existing user profile.
        
        Args:
            user_id: Firebase Auth user ID
            updates: Profile update data
            
        Returns:
            Updated profile data
            
        Raises:
            NotFoundError: If profile doesn't exist
            ValidationError: If update data is invalid
            DatabaseError: If database operation fails
        """
        try:
            # Check if profile exists
            doc_ref = self.db.collection(self.collection_name).document(user_id)
            doc = await self._run_async_operation(doc_ref.get)
            
            if not doc.exists:
                raise NotFoundError("Profile not found")
            
            current_data = doc.to_dict()
            
            # Prepare update document
            update_doc = {'updated_at': datetime.utcnow()}
            recalculate_bmi = False
            location_changed = False
            
            # Process updates
            if updates.height_cm is not None:
                update_doc['height_cm'] = updates.height_cm
                recalculate_bmi = True
            
            if updates.weight_kg is not None:
                update_doc['weight_kg'] = updates.weight_kg
                recalculate_bmi = True
            
            if updates.diet_type is not None:
                update_doc['diet_type'] = updates.diet_type.value
            
            if updates.user_goals is not None:
                update_doc['user_goals'] = [goal.value for goal in updates.user_goals]
            
            if updates.active_hours is not None:
                update_doc['active_hours'] = {
                    'start_time': updates.active_hours.start_time,
                    'end_time': updates.active_hours.end_time
                }
            
            if updates.location is not None:
                new_location = {
                    'latitude': updates.location.latitude,
                    'longitude': updates.location.longitude,
                    'city': updates.location.city,
                    'country': updates.location.country
                }
                update_doc['location'] = new_location
                
                # Check if location actually changed
                current_location = current_data.get('location', {})
                if (current_location.get('latitude') != new_location['latitude'] or
                    current_location.get('longitude') != new_location['longitude']):
                    location_changed = True
            
            if updates.weather_tag is not None:
                update_doc['weather_tag'] = updates.weather_tag
            
            # Recalculate BMI if height or weight changed
            if recalculate_bmi:
                height = update_doc.get('height_cm', current_data.get('height_cm'))
                weight = update_doc.get('weight_kg', current_data.get('weight_kg'))
                
                if height and weight:
                    metrics = self._calculate_profile_metrics(height, weight)
                    update_doc.update(metrics)
            
            # Fetch new weather data if location changed
            if location_changed:
                try:
                    from services import weather_service
                    location = update_doc['location']
                    weather_data = await weather_service.get_weather_by_location(
                        location['latitude'],
                        location['longitude'],
                        force_refresh=True
                    )
                    update_doc['current_weather_key'] = weather_data['location_key']
                except WeatherServiceError as e:
                    logger.warning(f"Could not update weather data: {str(e)}")
            
            # Apply updates
            await self._run_async_operation(doc_ref.update, update_doc)
            
            # Get updated profile
            updated_profile = await self.get_user_profile(user_id)
            
            logger.info(
                "Successfully updated user profile",
                user_id=user_id,
                updated_fields=list(update_doc.keys()),
                location_changed=location_changed
            )
            
            return updated_profile
            
        except NotFoundError:
            raise
        except Exception as e:
            logger.error("Error updating user profile", error=str(e), user_id=user_id)
            raise DatabaseError(f"Error updating profile: {str(e)}")
    
    async def delete_user_profile(self, user_id: str) -> bool:
        """
        Delete user profile.
        
        Args:
            user_id: Firebase Auth user ID
            
        Returns:
            Success status
            
        Raises:
            NotFoundError: If profile doesn't exist
            DatabaseError: If database operation fails
        """
        try:
            doc_ref = self.db.collection(self.collection_name).document(user_id)
            doc = await self._run_async_operation(doc_ref.get)
            
            if not doc.exists:
                raise NotFoundError("Profile not found")
            
            await self._run_async_operation(doc_ref.delete)
            
            logger.info("Successfully deleted user profile", user_id=user_id)
            return True
            
        except NotFoundError:
            raise
        except Exception as e:
            logger.error("Error deleting user profile", error=str(e), user_id=user_id)
            raise DatabaseError(f"Error deleting profile: {str(e)}")
    
    async def get_profiles_by_location(
        self, 
        latitude: float, 
        longitude: float, 
        radius_km: float = 10.0,
        limit: int = 100
    ) -> List[Dict[str, Any]]:
        """
        Get profiles within a certain radius of a location.
        
        Args:
            latitude: Center latitude
            longitude: Center longitude
            radius_km: Search radius in kilometers
            limit: Maximum number of results
            
        Returns:
            List of profiles within radius
        """
        try:
            # Note: This is a simplified implementation
            # For production, consider using geohash queries or GeoFire
            collection_ref = self.db.collection(self.collection_name)
            docs = collection_ref.limit(limit).stream()
            
            nearby_profiles = []
            for doc in docs:
                profile_data = doc.to_dict()
                profile_location = profile_data.get('location')
                
                if profile_location:
                    # Simple distance calculation (not accurate for large distances)
                    lat_diff = abs(profile_location['latitude'] - latitude)
                    lon_diff = abs(profile_location['longitude'] - longitude)
                    
                    # Rough approximation: 1 degree ≈ 111 km
                    distance_km = ((lat_diff ** 2 + lon_diff ** 2) ** 0.5) * 111
                    
                    if distance_km <= radius_km:
                        profile_data['profile_id'] = doc.id
                        profile_data['distance_km'] = round(distance_km, 2)
                        nearby_profiles.append(profile_data)
            
            # Sort by distance
            nearby_profiles.sort(key=lambda x: x['distance_km'])
            
            logger.info(
                f"Found {len(nearby_profiles)} profiles near location",
                latitude=latitude,
                longitude=longitude,
                radius_km=radius_km
            )
            
            return nearby_profiles
            
        except Exception as e:
            logger.error(
                "Error searching profiles by location",
                error=str(e),
                latitude=latitude,
                longitude=longitude
            )
            raise DatabaseError(f"Error searching profiles: {str(e)}")


# Global service instance
profile_service = ProfileService()