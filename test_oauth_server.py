#!/usr/bin/env python3
"""
Simple test server for Google OAuth endpoint
"""

import sys
import os
import json
import uuid
from datetime import datetime
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import uvicorn
from google.oauth2 import id_token
from google.auth.transport import requests as google_requests

# Add the backend to the path
sys.path.append('/home/sami/Desktop/bim-app/backend')

app = FastAPI(title="BIM App OAuth Test Server")

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # In production, specify your frontend URLs
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Google OAuth client ID
GOOGLE_CLIENT_ID = "1024801190122-au7sn9jh2i8gh2oqnb9vhq7g7b8fk3od.apps.googleusercontent.com"

# In-memory user storage for testing
test_users = {}

# Pydantic models
class GoogleLoginRequest(BaseModel):
    token: str

class UserResponse(BaseModel):
    id: str
    email: str
    name: str
    picture: str = ""

class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str
    user: UserResponse

def create_access_token(data: dict) -> str:
    """Create a mock JWT access token"""
    return f"access_token_{data['user_id']}"

def create_refresh_token(data: dict) -> str:
    """Create a mock JWT refresh token"""
    return f"refresh_token_{data['user_id']}"

@app.get("/")
async def root():
    """Health check endpoint"""
    return {"message": "BIM App OAuth Test Server", "status": "running"}

@app.post("/auth/google-login")
async def google_login(request: GoogleLoginRequest):
    """Handle Google OAuth sign-in"""
    try:
        # Verify the Google ID token
        idinfo = id_token.verify_oauth2_token(
            request.token, google_requests.Request(), GOOGLE_CLIENT_ID
        )
        
        # Extract user information
        email = idinfo["email"]
        name = idinfo.get("name", "")
        google_id = idinfo["sub"]
        picture = idinfo.get("picture", "")
        
        # Check if user exists
        existing_user = None
        for user_id, user_data in test_users.items():
            if user_data.get("email") == email:
                existing_user = user_data
                existing_user["user_id"] = user_id
                break
        
        if existing_user:
            # User exists, generate access token
            access_token = create_access_token(
                data={"user_id": existing_user["user_id"], "email": email}
            )
            refresh_token = create_refresh_token(data={"user_id": existing_user["user_id"]})
            
            return {
                "access_token": access_token,
                "refresh_token": refresh_token,
                "token_type": "bearer",
                "user": {
                    "id": existing_user["user_id"],
                    "email": email,
                    "name": name,
                    "picture": picture
                }
            }
        else:
            # Create new user
            new_user_id = str(uuid.uuid4())
            user_data = {
                "email": email,
                "name": name,
                "google_id": google_id,
                "picture": picture,
                "created_at": datetime.utcnow().isoformat(),
                "provider": "google"
            }
            
            test_users[new_user_id] = user_data
            
            # Generate tokens for new user
            access_token = create_access_token(
                data={"user_id": new_user_id, "email": email}
            )
            refresh_token = create_refresh_token(data={"user_id": new_user_id})
            
            return {
                "access_token": access_token,
                "refresh_token": refresh_token,
                "token_type": "bearer",
                "user": {
                    "id": new_user_id,
                    "email": email,
                    "name": name,
                    "picture": picture
                }
            }
            
    except ValueError as e:
        # Invalid token
        raise HTTPException(status_code=400, detail="Invalid Google token")
    except Exception as e:
        # General error
        print(f"Google login error: {e}")
        raise HTTPException(status_code=500, detail="Authentication failed")

@app.get("/auth/debug-users")
async def debug_users():
    """Debug endpoint to see stored users"""
    return {"users": test_users}

if __name__ == "__main__":
    print("🚀 Starting BIM App OAuth Test Server...")
    print("📋 Google Client ID configured")
    print("🔗 Server will run on http://localhost:8001")
    print("📊 Debug endpoint: http://localhost:8001/auth/debug-users")
    print("🔐 OAuth endpoint: http://localhost:8001/auth/google-login")
    print()
    
    uvicorn.run(app, host="0.0.0.0", port=8001, reload=False)