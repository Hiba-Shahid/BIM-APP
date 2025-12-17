# Google Sign-In Backend Integration

You need to add this endpoint to your FastAPI backend to handle Google authentication:

```python
from fastapi import APIRouter, HTTPException
from google.auth.transport import requests
from google.oauth2 import id_token
import json

router = APIRouter(prefix="/auth", tags=["authentication"])

# Your Google OAuth client ID (web)
GOOGLE_CLIENT_ID = "1024801190122-au7sn9jh2i8gh2oqnb9vhq7g7b8fk3od.apps.googleusercontent.com"

@router.post("/google-login")
async def google_login(google_auth: dict):
    """
    Handle Google Sign-In authentication
    Expects: {"id_token": "...", "email": "...", "display_name": "...", "photo_url": "..."}
    """
    try:
        id_token_jwt = google_auth.get("id_token")
        if not id_token_jwt:
            raise HTTPException(status_code=400, detail="ID token is required")
        
        # Verify the Google ID token
        try:
            # Specify the CLIENT_ID of the app that accesses the backend
            idinfo = id_token.verify_oauth2_token(id_token_jwt, requests.Request(), GOOGLE_CLIENT_ID)
            
            # ID token is valid. Get the user's Google Account ID from the decoded token.
            google_user_id = idinfo['sub']
            email = idinfo.get('email')
            name = idinfo.get('name')
            picture = idinfo.get('picture')
            
        except ValueError as e:
            # Invalid token
            raise HTTPException(status_code=401, detail=f"Invalid Google token: {str(e)}")
        
        # Check if user exists in your database, create if not
        # This is where you'd integrate with your user model
        user_data = {
            "uid": google_user_id,
            "email": email,
            "first_name": name.split(' ')[0] if name else '',
            "last_name": ' '.join(name.split(' ')[1:]) if name and ' ' in name else '',
            "email_verified": True,
            "provider": "google",
            "profile_picture": picture,
        }
        
        # Generate your app's access token for this user
        access_token = "your-generated-access-token"  # Replace with actual token generation
        refresh_token = "your-generated-refresh-token"  # Replace with actual token generation
        
        return {
            "success": True,
            "message": "Google authentication successful",
            "user": user_data,
            "tokens": {
                "access_token": access_token,
                "refresh_token": refresh_token,
                "expires_in": 3600
            }
        }
        
    except Exception as e:
        print(f"Google login error: {e}")
        raise HTTPException(status_code=500, detail="Internal server error during Google authentication")
```

Add this to your FastAPI main.py or routes file, and install the required Google libraries:

```bash
pip install google-auth google-auth-oauthlib google-auth-httplib2
```