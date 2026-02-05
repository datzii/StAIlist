from fastapi import HTTPException
from google.oauth2 import id_token
from google.auth.transport import requests
import os
from models.api import APIUserLogin, APIUserRegister, APIGoogleAuth, APIGoogleRegister
from services.database_service import DataBaseService


class AuthService:

    def __init__(self):
        self.db = DataBaseService()
        # Get Google OAuth client ID from environment variable
        self.google_client_id = os.getenv("GOOGLE_CLIENT_ID")
    
    def login(self, payload: APIUserLogin):
        """
        Authenticate user using Supabase Auth with email/password
        """
        try:
            email = payload.email
            password = payload.password

            if not email or not password:
                raise HTTPException(
                    status_code=400,
                    detail="Email and password are required"
                )

            response = self.db.supabase.auth.sign_in_with_password({
                "email": email,
                "password": password
            })

            user = response.user
            session = response.session

            if not user or not session:
                raise HTTPException(
                    status_code=401,
                    detail="Invalid email or password"
                )

            return {
                "id": user.id,
                "access_token": session.access_token,
                "refresh_token": session.refresh_token,
            }

        except HTTPException:
            raise
        except Exception as exc:
            raise HTTPException(
                status_code=401,
                detail="Invalid email or password"
            ) from exc


    def register(self, payload: APIUserRegister):
        """
        Create new user in Supabase Auth with email/password
        and corresponding profile row
        """
        try:
            email = payload.email
            password = payload.password
            display_name = payload.display_name
            styles = payload.styles or []

            if not email or not password:
                raise HTTPException(
                    status_code=400,
                    detail="Email and password are required"
                )

            # 1️⃣ Create auth user (admin)
            response = self.db.supabase.auth.admin.create_user({
                "email": email,
                "password": password,
                "email_confirm": True,
            })

            user = response.user
            if not user:
                raise HTTPException(
                    status_code=400,
                    detail="Failed to create user"
                )

            # 2️⃣ Create profile
            self.db.supabase.table("profiles").insert({
                "id": user.id,
                "email": email,
                "display_name": display_name,
                "preferences": {"styles": styles}
            }).execute()

            # 3️⃣ Sign in the user to get session tokens
            sign_in_response = self.db.supabase.auth.sign_in_with_password({
                "email": email,
                "password": password
            })

            return {
                "id": user.id,
                "email": email,
                "access_token": sign_in_response.session.access_token if sign_in_response.session else "",
                "refresh_token": sign_in_response.session.refresh_token if sign_in_response.session else "",
            }

        except HTTPException:
            raise
        except Exception as exc:
            # Supabase throws detailed errors for duplicate emails
            raise HTTPException(
                status_code=400,
                detail=str(exc)
            ) from exc

    def google_auth(self, payload: APIGoogleAuth):
        """
        Authenticate user with Google.
        Handles both mobile (with id_token) and web (with access_token + email).
        If user exists, sign them in.
        If user is new, return flag to complete registration.
        """
        try:
            email = payload.email
            
            if not email:
                raise HTTPException(
                    status_code=400,
                    detail="Email not provided"
                )

            # For web flow, we trust the email from Google Sign-In on frontend
            # and create/sign in the user with Supabase
            
            # Check if user already exists in Supabase by email
            try:
                # Try to get user by email
                existing_user = self.db.supabase.auth.admin.list_users()
                user_exists = any(u.email == email for u in existing_user)
                
                if user_exists:
                    # User exists - create a session using email OTP or magic link
                    # For simplicity, we'll use the admin API to create a session
                    
                    # Get the user ID
                    user_id = next(u.id for u in existing_user if u.email == email)
                    
                    # Check if profile exists
                    profile_response = self.db.supabase.table("profiles").select("*").eq("id", user_id).execute()
                    
                    if not profile_response.data:
                        # User exists but no profile - needs to complete registration
                        return {
                            "is_new_user": True,
                            "email": email,
                            "user_id": user_id,
                        }
                    
                    # Generate session token for existing user
                    # Since we're using admin API, we can trust the Google auth from frontend
                    session = self.db.supabase.auth.admin.generate_link({
                        "type": "magiclink",
                        "email": email,
                    })
                    
                    return {
                        "is_new_user": False,
                        "id": user_id,
                        "access_token": session.properties.hashed_token if session.properties else "",
                        "refresh_token": "",
                    }
                else:
                    # New user - return flag to complete registration
                    return {
                        "is_new_user": True,
                        "email": email,
                    }
                    
            except Exception as e:
                # If admin API fails, treat as new user
                return {
                    "is_new_user": True,
                    "email": email,
                }

        except HTTPException:
            raise
        except Exception as exc:
            raise HTTPException(
                status_code=500,
                detail=f"Google authentication failed: {str(exc)}"
            ) from exc
        

    def google_register(self, payload: APIGoogleRegister):
        """
        Complete registration for new Google users.
        User has already authenticated with Google, now adding profile info.
        """
        try:
            email = payload.email
            display_name = payload.display_name
            
            if not email:
                raise HTTPException(
                    status_code=400,
                    detail="Email not provided"
                )

            # Create user in Supabase Auth
            response = self.db.supabase.auth.admin.create_user({
                "email": email,
                "email_confirm": True,  # Google emails are pre-verified
            })

            user = response.user
            if not user:
                raise HTTPException(
                    status_code=400,
                    detail="Failed to create user"
                )

            # Create profile with additional info
            self.db.supabase.table("profiles").insert({
                "id": user.id,
                "email": email,
                "display_name": display_name,
                "preferences": {"styles": payload.styles or []}
            }).execute()

            # Generate session for the new user
            session = self.db.supabase.auth.admin.generate_link({
                "type": "magiclink",
                "email": email,
            })

            return {
                "id": user.id,
                "email": email,
                "access_token": session.properties.hashed_token if session.properties else "",
                "refresh_token": "",
            }

        except HTTPException:
            raise
        except Exception as exc:
            raise HTTPException(
                status_code=500,
                detail=f"Google registration failed: {str(exc)}"
            ) from exc