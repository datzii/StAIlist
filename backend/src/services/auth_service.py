from fastapi import HTTPException
from models.api import APIUserLogin, APIUserRegister
from services.database_service import DataBaseService


class AuthService:

    def __init__(self):
        self.db = DataBaseService()
    
    def login(self, payload: APIUserLogin):
        """
        Authenticate user using Supabase Auth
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
        Create new user in Supabase Auth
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

            return {
                "id": user.id,
                "email": email,
            }

        except HTTPException:
            raise
        except Exception as exc:
            # Supabase throws detailed errors for duplicate emails
            raise HTTPException(
                status_code=400,
                detail=str(exc)
            ) from exc
