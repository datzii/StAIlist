from fastapi.exceptions import HTTPException
from common.config import IMAGE_BUCKET
from services.database_service import DataBaseService

class GetClothesService:
    
    def __init__(self, user_id: str):
        self.user_id = user_id
        self.bucket_name = IMAGE_BUCKET
        self.table = "clothing_items"

    def get_all_clothes(self):
        """
        Retrieves all clothing items for the specified user.
        """
        try:
            db = DataBaseService()

            data = db.supabase.table(self.table).select(
                    "id, image_url, type, color, material, season"
                ).eq("user_id", self.user_id).execute()
            print(data)
            
            items = data.data

            # Generate temporary URLs for images (assuming they are in Supabase Storage bucket)
            result = []
            for item in items:
                # Replace 'your-bucket-name' with your actual bucket name
                temp_url = db.supabase.storage.from_(self.bucket_name).create_signed_url(item["image_url"], 7200)
                temp_url = temp_url['signedURL']
                result.append({
                    "id": item["id"],
                    "image_url": temp_url,
                    "internal_image_url": item["image_url"],
                    "type": item["type"],
                    "color": item["color"],
                    "material": item["material"],
                    "season": item["season"]
                })

            return result

        except Exception as e:
            raise HTTPException(status_code=500, detail=str(e))
        
    def get_clothing_item(self, item_id: str):
        """
        Retrieves a specific clothing item by its ID for the specified user.
        """
        try:
            db = DataBaseService()

            data = db.supabase.table(self.table).select(
                    "id, image_url, type, color, material, season"
                ).eq("user_id", self.user_id).eq("id", item_id).execute()
            print(data)
            
            items = data.data
            if not items:
                raise HTTPException(status_code=404, detail="Clothing item not found")

            item = items[0]

            # Generate temporary URL for image (assuming it is in Supabase Storage bucket)
            temp_url = db.supabase.storage.from_(self.bucket_name).create_signed_url(item["image_url"], 7200)
            temp_url = temp_url['signedURL']
            print("Temporary URL:", temp_url)
            result = {
                "id": item["id"],
                "image_url": temp_url,
                "internal_image_url": item["image_url"],
                "type": item["type"],
                "color": item["color"],
                "material": item["material"],
                "season": item["season"]
            }

            return result

        except Exception as e:
            raise HTTPException(status_code=500, detail=str(e))