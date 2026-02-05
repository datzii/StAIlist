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
        Authenticate user with Google ID token.
        If user exists, sign them in.
        If user is new, return flag to complete registration.
        """
        try:
            # Verify the Google ID token
            idinfo = id_token.verify_oauth2_token(
                payload.id_token,
                requests.Request(),
                self.google_client_id
            )

            # Extract user info from token
            email = idinfo.get('email')
            google_user_id = idinfo.get('sub')
            
            if not email:
                raise HTTPException(
                    status_code=400,
                    detail="Email not provided by Google"
                )

            # Try to sign in with Supabase using Google provider
            # Note: This uses Supabase's OAuth flow
            response = self.db.supabase.auth.sign_in_with_id_token({
                "provider": "google",
                "token": payload.id_token,
            })

            user = response.user
            session = response.session

            if not user or not session:
                raise HTTPException(
                    status_code=401,
                    detail="Failed to authenticate with Google"
                )

            # Check if profile exists
            profile_response = self.db.supabase.table("profiles").select("*").eq("id", user.id).execute()
            
            if not profile_response.data:
                # New user - needs to complete registration
                return {
                    "is_new_user": True,
                    "id_token": payload.id_token,
                    "email": email,
                }

            # Existing user - return session
            return {
                "is_new_user": False,
                "id": user.id,
                "access_token": session.access_token,
                "refresh_token": session.refresh_token,
            }

        except HTTPException:
            raise
        except ValueError as exc:
            # Invalid token
            raise HTTPException(
                status_code=401,
                detail="Invalid Google ID token"
            ) from exc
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
            # Verify the Google ID token again
            idinfo = id_token.verify_oauth2_token(
                payload.id_token,
                requests.Request(),
                self.google_client_id
            )

            email = idinfo.get('email')
            
            if not email:
                raise HTTPException(
                    status_code=400,
                    detail="Email not provided by Google"
                )

            # Sign in with Google to create/get the Supabase user
            response = self.db.supabase.auth.sign_in_with_id_token({
                "provider": "google",
                "token": payload.id_token,
            })

            user = response.user
            session = response.session

            if not user or not session:
                raise HTTPException(
                    status_code=401,
                    detail="Failed to authenticate with Google"
                )

            # Create profile with additional info
            self.db.supabase.table("profiles").insert({
                "id": user.id,
                "email": email,
                "display_name": payload.display_name,
                "preferences": {"styles": payload.styles or []}
            }).execute()

            return {
                "id": user.id,
                "email": email,
                "access_token": session.access_token,
                "refresh_token": session.refresh_token,
            }

        except HTTPException:
            raise
        except ValueError as exc:
            raise HTTPException(
                status_code=401,
                detail="Invalid Google ID token"
            ) from exc
        except Exception as exc:
            raise HTTPException(
                status_code=500,
                detail=f"Google registration failed: {str(exc)}"
            ) from exc