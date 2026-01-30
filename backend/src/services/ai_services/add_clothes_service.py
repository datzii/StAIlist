import io
import shutil
import uuid
from pathlib import Path

from fastapi import UploadFile

from common.config import GOOGLE_API_KEY, IMAGE_GENERATOR_LLM, REASONING_LLM
from common.utils import base64_to_pil, image_to_data_uri, pil_to_base64, pil_to_bytes, uri_to_image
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

    async def classify_clothing_item(self):
        try:
            db = DataBaseService()

            print("Starting")

            original_img = await self._read_upload()

            processed_img = self._crop_and_remove_background(original_img)

            print("Image cropped")

            final_img = self._standardize_canvas(processed_img)

            llm_response: ClothingItemAI = self._obtain_llm_classification(img=final_img)

            print("Image classified")
            
            image_bytes = pil_to_bytes(final_img)
            image_url = db.upload_image_bytes(
                image_bytes=image_bytes,
                storage_path=f"clothes/{self.user_id}",
                is_avatar=False
            )
        
            clothing_item = ClothingItem(
                **llm_response.model_dump(),
                id = uuid.uuid4(),
                user_id = self.user_id,
                image_url = image_url
            )

            print(clothing_item)
            
            db.insert_data(self.table, clothing_item)

            clothes_service = GetClothesService(self.user_id)

            return clothes_service.get_clothing_item(clothing_item.id)
        except Exception as e:
            print(f"Failed to insert clothing item {e}")
            raise

    def _standardize_canvas(self, img: Image.Image) -> Image.Image:
        TARGET_WIDTH = 768
        TARGET_HEIGHT = 1024

        canvas = Image.new(
            "RGBA",
            (TARGET_WIDTH, TARGET_HEIGHT),
            (255, 255, 255, 0)
        )

        img.thumbnail(
            (int(TARGET_WIDTH * 0.9), int(TARGET_HEIGHT * 0.9)),
            Image.LANCZOS
        )

        x = (TARGET_WIDTH - img.width) // 2
        y = (TARGET_HEIGHT - img.height) // 2

        canvas.paste(img, (x, y), img)
        return canvas

    async def _read_upload(self) -> Image.Image:
        """
        UploadFile -> PIL Image (in memory)
        """
        contents = await self.image.read()
        img = Image.open(io.BytesIO(contents))
        return img.convert("RGBA")


    def _crop_and_remove_background(self, img: Image.Image) -> Path:
        """Remove background from clothing item image using vision model"""

        image_b64 = pil_to_base64(img)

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


    def _obtain_llm_classification(self, img: Image.Image) -> ClothingItemAI:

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

        image_b64 = pil_to_base64(img)

        result = agent.invoke(
            {
                "messages": [HumanMessage(content=[
                    {"type": "text", "text": "Analyze this clothing item and extract structured attributes."},
                    {"type": "image", "base64": image_b64, "mime_type": "image/png"}
                ])]
            }
        )

        response = result["structured_response"]
        return response

