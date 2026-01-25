import base64
import os
from pathlib import Path
import shutil
from typing import List, Tuple
from uuid import UUID
import uuid

from common.config import BUCKET_NAME, GOOGLE_API_KEY, IMAGE_GENERATOR_LLM, REASONING_LLM
from common.utils import uri_to_image
from langchain.agents import create_agent
from langchain.messages import AIMessage, HumanMessage
from langchain_google_genai import ChatGoogleGenerativeAI
from models.clothing_item import ClothingItem
from models.outfit import AIOutfit, Outfit
from services.database_service import DataBaseService


class GenerateOutfitService:
    def __init__(self, user_id: UUID):
        self.user_id = user_id
        self.table = "outfits"

    def generate_outfit(self, selected_items: List[str], selected_item_ids: List[str]) -> dict:
        try:
            db = DataBaseService()

            clothes = self._get_images(db, selected_items)

            avatar = self._get_avatar_image(db)

            data = self._get_generated_outfit(clothes, avatar)

            url = db.upload_image_from_uri(data[0], f"outfits/{self.user_id}")

            ai_outfit = self._get_ai_classified_outfit(data[1])

            outfit = self._get_outfit_data(ai_outfit, url, selected_item_ids = selected_item_ids)

            db.insert_data(self.table, outfit)

            temp = db.supabase.storage.from_(BUCKET_NAME).create_signed_url(
                outfit.image_url,
                7200
            )
            temp_image_url = temp['signedURL']

            self._remove_temp_data()

            # TODO: Insert outfit items linking clothing items to outfit in database
            
            return {
                "id": outfit.id,
                "occasion": outfit.occasion,
                "weather_context": outfit.weather_context,
                "image_url": temp_image_url,
                "selected_items": selected_item_ids
            }
        except Exception as e:
            print(f"Failed to insert outfit item {e}")
            raise

    def _remove_temp_data(self):
        # Delete everything in the folder
        shutil.rmtree('images')
        # Recreate the empty folder
        os.makedirs('images')
    
    def _get_outfit_data(self, ai_outfit: AIOutfit, image_url: str, selected_item_ids: List[str]) -> Outfit:

        outfit = Outfit(
            **ai_outfit.model_dump(),
            user_id = self.user_id,
            image_url = image_url,
            clothing_items=selected_item_ids
        )

        return outfit
        
    
    def _get_ai_classified_outfit(self, outfit_image: str) -> AIOutfit:
        agent = self._get_outfit_classifier_agent()

        result = agent.invoke(
            {
                "messages": [
                    HumanMessage(
                        content=[
                            {"type": "text", "text": "Classify the occasion and weather context of the outfit in the image."},
                            {"type": "image", "base64": outfit_image, "mime_type": "image/png"}
                        ]
                    )
                ]
            }
        )

        response = result["structured_response"]

        print("Outfit classified:", response)

        return response

    def _get_generated_outfit(self, clothes: List[str], avatar: str) -> List[str]:

        agent = self._get_outfit_agent()

        result = agent.invoke(
            self._generate_invocation_message(clothes, avatar)
        )

        ai_message = result["messages"][-1]
        # print(ai_message)
        if len(ai_message.content) < 2:
            data_uri = ai_message.content[0]['image_url']['url']  # Adjust based on actual response structure
        else:
            data_uri = ai_message.content[1]['image_url']['url']
        if not isinstance(data_uri, str):
            raise ValueError("data_uri is not a string")

        # FOR DEBUGGING PURPOSES
        # TODO: DELETE IN THE FUTURE
        base64_data = uri_to_image(data_uri, "outfit.png")

        print("Generated outfit image data URI obtained.")

        return [data_uri, base64_data]

    def _generate_invocation_message(self, clothes: List[str], avatar: str) -> dict:
        contents = []
        contents.append({"type": "text", "text": "Generate an image of the person wearing the selected clothing items. Make sure the clothes fit well and look natural on the person. The first image you will receive will be the avatar of the person. Then, you will receive the clothes you must fit on the person.\n DON'T FORGET TO PUT EVERY CLOTHING ITEM ON THE PERSON."})
        contents.append({"type": "image", "base64": avatar, "mime_type": "image/png"})
        for cloth in clothes:
            contents.append({"type": "image", "base64": cloth, "mime_type": "image/png"})

        print(len(contents))
        
        return {
            "messages": [HumanMessage(content=contents)]
        }


    def _get_images(self, db: DataBaseService, selected_items: List[str]) -> List[str]:
        images = []
        for item_id in selected_items:
            # Retrieve image base64 from database
            try:
                image_base64 = db.get_image_base64(
                    bucket_name=BUCKET_NAME,
                    image_key=item_id
                )
                images.append(image_base64)
                filename = Path(item_id).name 
                Path("images").mkdir(exist_ok=True)
                image_bytes = base64.b64decode(image_base64)

                with open(f"images/{filename}", "wb") as f:
                    f.write(image_bytes)

            except FileNotFoundError as e:
                print(f"Error retrieving image for item {item_id}: {e}")
        return images

    def _get_avatar_image(self, db: DataBaseService) -> str:
        avatar_image = db.get_image_base64(
            bucket_name=BUCKET_NAME,
            image_key=f"avatars/{self.user_id}.png"
        )
        return avatar_image

    def _get_outfit_agent(self):
        model = ChatGoogleGenerativeAI(
            model = IMAGE_GENERATOR_LLM, 
            api_key = GOOGLE_API_KEY
        )

        agent = create_agent(
            model=model,
            system_prompt="You are a really good stylist. Your task will be to generate an image of a person wearing the selected clothing items." \
            "So you will receive an image of the person and different images of clothing items. Your task is to generate a new image of the person wearing those clothes." \
            "Make sure the clothes fit well and look natural on the person." \
            "IMPORTANT:\n You must put every clothing item on the person and you must not cut the person or the clothes in the final image."
            ,
            name="Outfit Generation Agent"
        )

        return agent
    
    def _get_outfit_classifier_agent(self):
        model = ChatGoogleGenerativeAI(
            model = REASONING_LLM, 
            api_key = GOOGLE_API_KEY
        )

        agent = create_agent(
            model=model,
            system_prompt="You are a really good stylist and outfit classifier. Your task will be to classify outfits based on occasion and weather context.",
            name="Outfit Classifier Agent",
            response_format=AIOutfit
        )

        return agent
    
