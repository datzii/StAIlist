from fastapi.exceptions import HTTPException
from common.config import IMAGE_BUCKET
from services.database_service import DataBaseService

class GetAvatarService:
    
    def __init__(self, user_id: str):
        self.user_id = user_id
        self.bucket_name = IMAGE_BUCKET
        self.table = "profiles"

    def get_avatar(self):
        """
        Retrieves all clothing items for the specified user.
        """
        try:
            db = DataBaseService()

            data = db.supabase.table(self.table).select(
                    "avatar_url"
                ).eq("id", self.user_id).execute()
            print(data)
            
            items = data.data

            # Generate temporary URLs for images (assuming they are in Supabase Storage bucket)
            temp_url = db.supabase.storage.from_(self.bucket_name).create_signed_url(items[0]["avatar_url"], 7200)
            temp_url = temp_url['signedURL']

            return temp_url

        except Exception as e:
            raise HTTPException(status_code=500, detail=str(e))