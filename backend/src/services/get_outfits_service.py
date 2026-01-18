from fastapi import HTTPException
from typing import List, Dict
from common.config import IMAGE_BUCKET
from services.database_service import DataBaseService

SIGNED_URL_TTL = 7200  # seconds


class GetOutfitsService:
    def __init__(self, user_id: str):
        self.user_id = user_id
        self.bucket_name = IMAGE_BUCKET
        self.table = "outfits"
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
                .select("id, occasion, weather_context, image_url, created_at")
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
                    "occasion": outfit["occasion"],
                    "weather_context": outfit["weather_context"],
                    "image_url": signed_url,
                    "created_at": outfit["created_at"],
                })

            return result

        except Exception as exc:
            raise HTTPException(
                status_code=500,
                detail="Failed to retrieve outfits"
            ) from exc
