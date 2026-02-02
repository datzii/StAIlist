from fastapi import HTTPException
from typing import List, Dict, Optional
from common.config import IMAGE_BUCKET
from services.database_service import DataBaseService
from models.outfit import OutfitFolder

SIGNED_URL_TTL = 7200  # seconds


class OutfitsService:
    def __init__(self, user_id: str):
        self.user_id = user_id
        self.bucket_name = IMAGE_BUCKET
        self.table = "outfits"
        self.folders_table = "outfit_folders"
        self.db = DataBaseService()

    def get_all_outfits(self) -> List[Dict]:
        """
        Retrieve all outfits for the specified user
        and return signed image URLs.
        """
        try:
            response = (
                self.db.supabase
                .table(self.table)
                .select("id, title, occasion, weather_context, image_url, folder_id, is_favorite, created_at, clothing_items")
                .eq("user_id", self.user_id)
                .order("created_at", desc=True)
                .execute()
            )

            outfits = response.data or []
            result = []

            for outfit in outfits:
                signed_url = None

                if outfit.get("image_url"):
                    signed = self.db.supabase.storage.from_(
                        self.bucket_name
                    ).create_signed_url(
                        outfit["image_url"],
                        SIGNED_URL_TTL
                    )

                    if signed and "signedURL" in signed:
                        signed_url = signed["signedURL"]

                result.append({
                    "id": outfit["id"],
                    "title": outfit.get("title"),
                    "occasion": outfit["occasion"],
                    "weather_context": outfit["weather_context"],
                    "image_url": signed_url,
                    "folder_id": outfit.get("folder_id"),
                    "is_favorite": outfit.get("is_favorite", False),
                    "created_at": outfit["created_at"],
                    "clothing_items": outfit["clothing_items"]
                })

            return result

        except Exception as exc:
            raise HTTPException(
                status_code=500,
                detail="Failed to retrieve outfits"
            ) from exc

    def update_outfit(self, outfit_id: str, title: Optional[str] = None, folder_id: Optional[str] = None, is_favorite: Optional[bool] = None) -> Dict:
        """
        Update an outfit's title, folder, or favorite status.
        """
        try:
            update_data = {}
            if title is not None:
                update_data["title"] = title
            if folder_id is not None:
                update_data["folder_id"] = folder_id if folder_id != "" else None
            if is_favorite is not None:
                update_data["is_favorite"] = is_favorite

            if not update_data:
                raise HTTPException(status_code=400, detail="No update data provided")

            response = (
                self.db.supabase
                .table(self.table)
                .update(update_data)
                .eq("id", outfit_id)
                .eq("user_id", self.user_id)
                .execute()
            )

            if not response.data:
                raise HTTPException(status_code=404, detail="Outfit not found")

            return response.data[0]

        except HTTPException:
            raise
        except Exception as exc:
            raise HTTPException(
                status_code=500,
                detail="Failed to update outfit"
            ) from exc

    def delete_outfit(self, outfit_id: str) -> None:
        try:
            # 1. Get the outfit (validate ownership)
            response = (
                self.db.supabase
                .table(self.table)
                .select("id, image_url")
                .eq("id", outfit_id)
                .eq("user_id", self.user_id)
                .single()
                .execute()
            )

            outfit = response.data

            if not outfit:
                raise HTTPException(
                    status_code=404,
                    detail="Outfit not found"
                )

            # 2. Delete image from storage (if exists)
            image_path = outfit.get("image_url")
            if image_path:
                self.db.supabase.storage.from_(
                    self.bucket_name
                ).remove([image_path])

            # 3. Delete outfit record
            (
                self.db.supabase
                .table(self.table)
                .delete()
                .eq("id", outfit_id)
                .eq("user_id", self.user_id)
                .execute()
            )

        except HTTPException:
            raise
        except Exception as exc:
            raise HTTPException(
                status_code=500,
                detail="Failed to delete outfit"
            ) from exc

    # --- FOLDER METHODS ---

    def get_all_folders(self) -> List[Dict]:
        """
        Retrieve all outfit folders for the specified user.
        """
        try:
            response = (
                self.db.supabase
                .table(self.folders_table)
                .select("id, name, is_favorites, created_at")
                .eq("user_id", self.user_id)
                .order("created_at", desc=False)
                .execute()
            )

            return response.data or []

        except Exception as exc:
            raise HTTPException(
                status_code=500,
                detail="Failed to retrieve folders"
            ) from exc

    def create_folder(self, name: str, is_favorites: bool = False) -> Dict:
        """
        Create a new outfit folder.
        """
        try:
            folder = OutfitFolder(
                user_id=self.user_id,
                name=name,
                is_favorites=is_favorites
            )

            self.db.insert_data(self.folders_table, folder)

            return {
                "id": str(folder.id),
                "name": folder.name,
                "is_favorites": folder.is_favorites,
                "created_at": folder.created_at.isoformat()
            }

        except Exception as exc:
            raise HTTPException(
                status_code=500,
                detail="Failed to create folder"
            ) from exc

    def update_folder(self, folder_id: str, name: Optional[str] = None) -> Dict:
        """
        Update a folder's name.
        """
        try:
            update_data = {}
            if name is not None:
                update_data["name"] = name

            if not update_data:
                raise HTTPException(status_code=400, detail="No update data provided")

            response = (
                self.db.supabase
                .table(self.folders_table)
                .update(update_data)
                .eq("id", folder_id)
                .eq("user_id", self.user_id)
                .execute()
            )

            if not response.data:
                raise HTTPException(status_code=404, detail="Folder not found")

            return response.data[0]

        except HTTPException:
            raise
        except Exception as exc:
            raise HTTPException(
                status_code=500,
                detail="Failed to update folder"
            ) from exc

    def delete_folder(self, folder_id: str) -> None:
        """
        Delete a folder (outfits in it will have folder_id set to null).
        """
        try:
            # Check if folder exists and belongs to user
            response = (
                self.db.supabase
                .table(self.folders_table)
                .select("id")
                .eq("id", folder_id)
                .eq("user_id", self.user_id)
                .single()
                .execute()
            )

            if not response.data:
                raise HTTPException(status_code=404, detail="Folder not found")

            # Delete the folder (outfits will have folder_id set to NULL via FK constraint)
            (
                self.db.supabase
                .table(self.folders_table)
                .delete()
                .eq("id", folder_id)
                .eq("user_id", self.user_id)
                .execute()
            )

        except HTTPException:
            raise
        except Exception as exc:
            raise HTTPException(
                status_code=500,
                detail="Failed to delete folder"
            ) from exc
