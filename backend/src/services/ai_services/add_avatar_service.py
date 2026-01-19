import shutil
import uuid
from pathlib import Path

from fastapi import UploadFile

from common.config import GOOGLE_API_KEY
from common.utils import image_to_data_uri, uri_to_image
from langchain.agents import create_agent
from langchain.messages import AIMessage, HumanMessage
from langchain_google_genai import ChatGoogleGenerativeAI
from models.clothing_item import ClothingItem, ClothingItemAI
from services.database_service import DataBaseService
from services.get_avatar_service import GetAvatarService


class AddAvatarService:

    def __init__(self, user_id: str, image: UploadFile):
        self.user_id = user_id
        self.image = image

    def add_avatar(self):
        try:
            db = DataBaseService()

            temp_dir = Path("images")
            temp_dir.mkdir(exist_ok=True)

            original_path = temp_dir / f"{uuid.uuid4()}.png"

            with open(original_path, "wb") as buffer:
                shutil.copyfileobj(self.image.file, buffer)

            processed_path = self._straight_and_remove_background(original_path)

            base_dir = Path(__file__).resolve().parent

            # Navigate to backend/images
            image_path = base_dir / ".." / ".." / ".." / ".." / processed_path
            image_path = image_path.resolve()

            file_path_in_storage = db.upload_image(image_path, f"avatars/{self.user_id}", True)

            db.update_avatar(self.user_id, file_path_in_storage)

            # Delete local image file after processing
            original_path.unlink(missing_ok=True)
            processed_path.unlink(missing_ok=True)

            avatar_service = GetAvatarService(self.user_id)

            return {
                "url": avatar_service.get_avatar()
            }
        except Exception as e:
            print(f"Failed to insert avatar {e}")
            raise

    def _straight_and_remove_background(self, image_path: Path) -> Path:
        """Remove background from clothing item image using vision model"""

        image_data_uri = image_to_data_uri(image_path)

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
                    {"type": "image", "base64": image_data_uri, "mime_type": "image/png"}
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

        uri_to_image(data_uri, image_path)

        return image_path
