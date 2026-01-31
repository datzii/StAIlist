import base64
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

    def insert_data(self, table: str, data) -> str:
        response = self.supabase.table(table).insert(
            data.model_dump(mode="json")
        ).execute()
        
        print(response)
        return response.data[0]["id"]


    def update_avatar(self, user_id: str, avatar_url: str):
        response = self.supabase.table("profiles").update(
            {"avatar_url": avatar_url}
        ).eq("id", user_id).execute()

        print(response)

    def get_image_base64(
        self,
        bucket_name: str,
        image_key: str
    ) -> str:
        """
        Retrieves raw image bytes from Supabase Storage and converts to base 64
        """
        response = self.supabase.storage.from_(bucket_name).download(image_key)

        if response is None:
            raise FileNotFoundError(f"Image not found at {image_key} in bucket {bucket_name}")

        return base64.b64encode(response).decode("utf-8")
    
    def upload_image_bytes(
        self,
        image_bytes: bytes,
        storage_path: str,
        is_avatar: bool = False,
        content_type: str = "image/png"
    ) -> str:
        """
        Upload raw image bytes to Supabase Storage.

        Args:
            image_bytes: Raw PNG/JPEG bytes
            storage_path: e.g. clothes/{user_id}
            is_avatar: If True, overwrite deterministic path
        Returns:
            storage key (path inside bucket)
        """

        if is_avatar:
            file_path = f"{storage_path}.png"
        else:
            file_path = f"{storage_path}/{uuid.uuid4().hex}.png"

        # Try update first, fallback to upload
        try:
            self.supabase.storage.from_(IMAGE_BUCKET).update(
                file_path,
                image_bytes,
                {"content-type": content_type}
            )
        except Exception:
            self.supabase.storage.from_(IMAGE_BUCKET).upload(
                file_path,
                image_bytes,
                {"content-type": content_type}
            )

        return file_path

    def upload_image_from_data_uri(
        self,
        data_uri: str,
        storage_path: str,
        is_avatar: bool = False
    ) -> str:
        """
        Upload base64 data URI directly to Supabase Storage.
        """
        if "," in data_uri:
            _, base64_data = data_uri.split(",", 1)
        else:
            base64_data = data_uri

        image_bytes = base64.b64decode(base64_data)

        return self.upload_image_bytes(
            image_bytes=image_bytes,
            storage_path=storage_path,
            is_avatar=is_avatar
        )
    
    def upload_image_from_uri(self, data_uri: str, storage_path: str, is_avatar: bool = False) -> str:
        """
        Uploads an image to Supabase Storage from a base64 data URI.

        Args:
            data_uri: Base64 data URI of the image to upload.
            storage_path: Folder/bucket path inside Supabase Storage.
        Returns:
            The public URL of the uploaded image.
        """
        header, base64_data = data_uri.split(",", 1)  # split off the prefix
        img_bytes = base64.b64decode(base64_data)

        # Generate a unique filename to avoid overwriting
        if is_avatar:
            file_path_in_storage = f"{storage_path}.png"
        else:
            unique_filename = f"{uuid.uuid4().hex}.png"
            file_path_in_storage = f"{storage_path}/{unique_filename}"

        print(f"Uploading image to: {file_path_in_storage}")

        try:
            # Upload the image
            response = self.supabase.storage.from_(IMAGE_BUCKET).upload(file_path_in_storage, img_bytes)
            
            print(response)
            
            return file_path_in_storage
        except Exception as e:
            print(f"Failed to upload image: {e}")
            raise
    

    def upload_image(self, local_image_name: str, storage_path: str, is_avatar: bool = False) -> str:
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
        if is_avatar:
            file_path_in_storage = f"{storage_path}.png"
        else:
            unique_filename = f"{uuid.uuid4().hex}.png"
            file_path_in_storage = f"{storage_path}/{unique_filename}"

        print(f"Uploading image to: {file_path_in_storage}")

        try:
        # Upload the image
            with open(image_file, "rb") as f:
                data = f.read()
                try:
                    response = self.supabase.storage.from_(IMAGE_BUCKET).update(file_path_in_storage, data)
                except Exception:
                    response = self.supabase.storage.from_(IMAGE_BUCKET).upload(file_path_in_storage, data)
            
            print(response)
            
            return file_path_in_storage
        except Exception as e:
            print(f"Failed to upload image: {e}")
            raise