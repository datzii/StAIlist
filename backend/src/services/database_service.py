import os
import uuid
from pathlib import Path

from common.config import IMAGE_BUCKET, SUPABASE_SERVICE_KEY, SUPABASE_URL
from supabase import create_client


class DataBaseService:

    def __init__(self):
        self.supabase =  create_client(
            supabase_url=SUPABASE_URL,
            supabase_key=SUPABASE_SERVICE_KEY
        )

    def insert_data(self, data):
        response = self.supabase.table("clothing_items").insert(
            data.model_dump(mode="json")
        ).execute()
        
        print(response)

    def update_avatar(self, user_id: str, avatar_url: str):
        response = self.supabase.table("profiles").update(
            {"avatar_url": avatar_url}
        ).eq("id", user_id).execute()

        print(response)

    def upload_image(self, local_image_name: str, storage_path: str) -> str:
        """
        Uploads an image to Supabase Storage.

        Args:
            local_image_path: Path to the local image to upload.
            storage_path: Folder/bucket path inside Supabase Storage.

        Returns:
            The public URL of the uploaded image.
        """
        base_dir = Path(__file__).resolve().parent

        print(base_dir)
        # Navigate to backend/images
        image_path = base_dir / ".." / ".." / ".." / "images" / local_image_name
        image_path = image_path.resolve()

        print(image_path)
        # Ensure file exists
        image_file = Path(image_path)
        if not image_file.exists():
            raise FileNotFoundError(f"Image not found: {local_image_name}")

        # Generate a unique filename to avoid overwriting
        unique_filename = f"{uuid.uuid4().hex}{image_file.suffix}"
        file_path_in_storage = f"{storage_path}/{unique_filename}"

        try:
        # Upload the image
            with open(image_file, "rb") as f:
                data = f.read()
                response = self.supabase.storage.from_(IMAGE_BUCKET).upload(file_path_in_storage, data)
            
            print(response)
            
            return file_path_in_storage
        except Exception as e:
            print(f"Failed to upload image: {e}")
            raise