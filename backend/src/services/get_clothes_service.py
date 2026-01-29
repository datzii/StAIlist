from fastapi.exceptions import HTTPException
from common.config import IMAGE_BUCKET
from models.api import APIUpdateClothingItem
from services.database_service import DataBaseService

class GetClothesService:
    
    def __init__(self, user_id: str):
        self.user_id = user_id
        self.bucket_name = IMAGE_BUCKET
        self.table = "clothing_items"
        self.db = DataBaseService()

    def get_all_clothes(self):
        """
        Retrieves all clothing items for the specified user.
        """
        try:

            data = self.db.supabase.table(self.table).select(
                    "id, image_url, type, color, material, season"
                ).eq("user_id", self.user_id).execute()
            print(data)
            
            items = data.data

            # Generate temporary URLs for images (assuming they are in Supabase Storage bucket)
            result = []
            for item in items:
                # Replace 'your-bucket-name' with your actual bucket name
                temp_url = self.db.supabase.storage.from_(self.bucket_name).create_signed_url(item["image_url"], 7200)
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
            data = self.db.supabase.table(self.table).select(
                    "id, image_url, type, color, material, season"
                ).eq("user_id", self.user_id).eq("id", item_id).execute()
            print(data)
            
            items = data.data
            if not items:
                raise HTTPException(status_code=404, detail="Clothing item not found")

            item = items[0]

            # Generate temporary URL for image (assuming it is in Supabase Storage bucket)
            temp_url = self.db.supabase.storage.from_(self.bucket_name).create_signed_url(item["image_url"], 7200)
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
        
    def delete_clothing_item(self, clothing_item_id: str) -> None:
        try:
            # 1. Retrieve the item to validate ownership
            response = (
                self.db.supabase
                .table(self.table)
                .select("id, image_url")
                .eq("id", clothing_item_id)
                .eq("user_id", self.user_id)
                .single()
                .execute()
            )
            
            item = response.data
            if not item:
                raise HTTPException(status_code=404, detail="Clothing item not found")

            # 2. Delete the image from storage if it exists
            image_path = item.get("image_url")
            if image_path:
                self.db.supabase.storage.from_(self.bucket_name).remove([image_path])

            # 3. Delete the database record
            (
                self.db.supabase
                .table(self.table)
                .delete()
                .eq("id", clothing_item_id)
                .eq("user_id", self.user_id)
                .execute()
            )

        except HTTPException:
            raise
        except Exception as exc:
            raise HTTPException(
                status_code=500,
                detail=f"Failed to delete clothing item: {exc}"
            ) from exc

    def update_clothing_item(self, clothing_item_id: str, payload: APIUpdateClothingItem) -> dict:
        try:
            # Update the clothing item with new attributes
            print("Updating clothing item:", clothing_item_id, "with payload:", payload)
            response = (
                self.db.supabase
                .table(self.table)
                .update({
                    "type": payload.type,
                    "color": payload.color,
                    "season": payload.season,
                    "material": payload.material
                })
                .eq("id", clothing_item_id)
                .eq("user_id", self.user_id)
                .execute()
            )
            print(response)
            updated_item = response.data
            if not updated_item:
                raise HTTPException(status_code=404, detail="Clothing item not found")

            return self.get_clothing_item(updated_item[0]['id'])

        except HTTPException:
            raise
        except Exception as exc:
            raise HTTPException(
                status_code=500,
                detail=f"Failed to update clothing item: {exc}"
            ) from exc