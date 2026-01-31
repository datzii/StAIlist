import io
import shutil
import uuid
from pathlib import Path

from common.config import GOOGLE_API_KEY
from common.utils import base64_to_pil, pil_to_base64, pil_to_bytes
from fastapi import UploadFile
from langchain.agents import create_agent
from langchain.messages import AIMessage, HumanMessage
from langchain_google_genai import ChatGoogleGenerativeAI
from models.clothing_item import ClothingItem, ClothingItemAI
from PIL import Image
from services.database_service import DataBaseService
from services.get_avatar_service import GetAvatarService


class AddAvatarService:

    def __init__(self, user_id: str, image: UploadFile):
        self.user_id = user_id
        self.image = image

    async def add_avatar(self):
        try:
            db = DataBaseService()

            original_img = await self._read_upload()

            processed_img = self._straight_and_remove_background(original_img)

            img_bytes = pil_to_bytes(processed_img)

            file_path_in_storage = db.upload_image_bytes(
                image_bytes=img_bytes,
                storage_path = f"avatars/{self.user_id}",
                is_avatar = True
            )

            db.update_avatar(self.user_id, file_path_in_storage)

            avatar_service = GetAvatarService(self.user_id)

            return avatar_service.get_avatar()
        
        except Exception as e:
            print(f"Failed to insert avatar {e}")
            raise

    async def _read_upload(self) -> Image.Image:
        """
        UploadFile -> PIL Image (in memory)
        """
        contents = await self.image.read()
        img = Image.open(io.BytesIO(contents))
        return img.convert("RGBA")
    

    def _straight_and_remove_background(self, img: Image.Image) -> Image.Image:
        """Remove background from clothing item image using vision model"""

        image_b64 = pil_to_base64(img)

        model = ChatGoogleGenerativeAI(
            model = "gemini-2.5-flash-image", 
            api_key = GOOGLE_API_KEY
        )

        agent = create_agent(
            model=model,
            system_prompt="You are a helpful assistant",
            name="Remove background agent"
        )

        result = agent.invoke(
            {
                "messages": [HumanMessage(content=[
                    {"type": "text", "text": "Tranform the background from this image to be white. Make the person to be in a straight position. If some body parts of the person are not visible, add them (for example, missing feet due to the photo)"},
                    {"type": "image", "base64": image_b64, "mime_type": "image/png"}
                ])]
            }
        )

        ai_message = result["messages"][-1]
        if len(ai_message.content) < 2:
            data_uri = ai_message.content[0]['image_url']['url']  # Adjust based on actual response structure
        else:
            data_uri = ai_message.content[1]['image_url']['url']
        if not isinstance(data_uri, str):
            raise ValueError("data_uri is not a string")

        return base64_to_pil(data_uri)
