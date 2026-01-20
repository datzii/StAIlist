import shutil
import uuid
from pathlib import Path

from fastapi import UploadFile

from common.config import GOOGLE_API_KEY, IMAGE_GENERATOR_LLM, REASONING_LLM
from common.utils import image_to_data_uri, uri_to_image
from langchain.agents import create_agent
from langchain.messages import AIMessage, HumanMessage
from langchain_google_genai import ChatGoogleGenerativeAI
from models.clothing_item import ClothingItem, ClothingItemAI, ClothingType
from services.database_service import DataBaseService
from services.get_clothes_service import GetClothesService
from PIL import Image

class ClassifyClothingItemService:

    def __init__(self, user_id: str, image: UploadFile):
        self.user_id = user_id
        self.image = image
        self.table = "clothing_items"

    def classify_clothing_item(self):
        try:
            db = DataBaseService()

            temp_dir = Path("images")
            temp_dir.mkdir(exist_ok=True)

            original_path = temp_dir / f"{uuid.uuid4()}.png"

            with open(original_path, "wb") as buffer:
                shutil.copyfileobj(self.image.file, buffer)

            processed_path = self._crop_and_remove_background(original_path)

            base_dir = Path(__file__).resolve().parent

            # Navigate to backend/images
            image_path = base_dir / ".." / ".." / ".." / ".." / processed_path
            image_path = image_path.resolve()

            # Create standard canvas 1024x1024
            TARGET_WIDTH  = 768
            TARGET_HEIGHT = 1024 
            # Transparent background for final storage (RGBA with 0 alpha)
            img = Image.open(image_path).convert("RGBA")
            canvas = Image.new("RGBA", (TARGET_WIDTH, TARGET_HEIGHT), (255, 255, 255, 0))
            img.thumbnail((TARGET_WIDTH*0.9, TARGET_HEIGHT*0.9), Image.LANCZOS)

            x = (TARGET_WIDTH - img.width) // 2
            y = (TARGET_HEIGHT - img.height) // 2

            canvas.paste(img, (x, y), img)

            canvas.save(image_path, format="PNG")

            file_path_in_storage = db.upload_image(image_path, f"clothes/{self.user_id}")

            llm_response: ClothingItemAI = self._obtain_llm_classification(image_path=original_path)
        
            clothing_item = ClothingItem(
                **llm_response.model_dump(),
                id = uuid.uuid4(),
                user_id = self.user_id,
                image_url = file_path_in_storage
            )

            print(clothing_item)
            
            db.insert_data(self.table, clothing_item)

            # Delete local image file after processing
            original_path.unlink(missing_ok=True)
            processed_path.unlink(missing_ok=True)

            clothes_service = GetClothesService(self.user_id)

            return clothes_service.get_clothing_item(clothing_item.id)
        except Exception as e:
            print(f"Failed to insert clothing item {e}")
            raise

    def _crop_and_remove_background(self, image_path: Path) -> Path:
        """Remove background from clothing item image using vision model"""

        image_data_uri = image_to_data_uri(image_path)

        model = ChatGoogleGenerativeAI(
            model = IMAGE_GENERATOR_LLM, 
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
                    {"type": "text", "text": "Remove the background from this clothing item image. Fix any wrinkles to make the garment look neat and ironed. Remove any hangers, artifacts or non desired elements. Keep only the clothing item with a white background. If the garment is folded, unfold it digitally and present it in a flat, front-facing product layout. Preserve the original color, texture, fabric details, stitching, and proportions without stylization. Do not add any new elements or alter the design. Return the image as base64."},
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


    def _obtain_llm_classification(self, image_path: Path) -> ClothingItemAI:

        model = ChatGoogleGenerativeAI(
            model = REASONING_LLM, 
            api_key = GOOGLE_API_KEY
        )

        agent = create_agent(
            model=model,
            system_prompt="You are a helpful assistant",
            name="Clothing Items classifier",
            response_format=ClothingItemAI
        )

        image_data_uri = image_to_data_uri(image_path)

        result = agent.invoke(
            {
                "messages": [HumanMessage(content=[
                    {"type": "text", "text": "Analyze this clothing item and extract structured attributes."},
                    {"type": "image", "base64": image_data_uri, "mime_type": "image/png"}
                ])]
            }
        )

        response = result["structured_response"]
        return response

