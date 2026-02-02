import base64
import os
from pathlib import Path
import shutil
from typing import List, Tuple
from uuid import UUID
import uuid

from common.config import BUCKET_NAME, GOOGLE_API_KEY, IMAGE_GENERATOR_LLM, REASONING_LLM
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

    def generate_outfit(self, selected_items: List[str], selected_item_ids: List[str], title: str = None, folder_id: str = None) -> dict:
        try:
            db = DataBaseService()

            clothes = self._get_clothing_images(db, selected_items)

            avatar = self._get_avatar_image(db)

            outfit_data_uri, outfit_base_64 = self._generated_outfit_image(clothes, avatar)

            outfit_image_path = db.upload_image_from_data_uri(
                data_uri=outfit_data_uri,
                storage_path = f"outfits/{self.user_id}",
                is_avatar=False
            )

            ai_outfit = self._get_ai_classified_outfit(outfit_base_64)

            outfit = self._get_outfit_data(ai_outfit, outfit_image_path, selected_item_ids=selected_item_ids, title=title, folder_id=folder_id)

            db.insert_data(self.table, outfit)

            temp = db.supabase.storage.from_(BUCKET_NAME).create_signed_url(
                outfit.image_url,
                7200
            )
            temp_image_url = temp['signedURL']
            
            return {
                "id": outfit.id,
                "title": outfit.title,
                "occasion": outfit.occasion,
                "weather_context": outfit.weather_context,
                "image_url": temp_image_url,
                "folder_id": str(outfit.folder_id) if outfit.folder_id else None,
                "is_favorite": outfit.is_favorite,
                "selected_items": selected_item_ids
            }
        except Exception as e:
            print(f"Failed to insert outfit item {e}")
            raise
    
    def _get_outfit_data(self, ai_outfit: AIOutfit, image_url: str, selected_item_ids: List[str], title: str = None, folder_id: str = None) -> Outfit:

        outfit = Outfit(
            **ai_outfit.model_dump(),
            user_id = self.user_id,
            title = title,
            image_url = image_url,
            folder_id = folder_id if folder_id else None,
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

    def _generated_outfit_image(self, clothes: List[str], avatar: str) -> tuple[str, str]:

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

        # Extract pure base64 (no prefix) for classifier
        _, base64_data = data_uri.split(",", 1)

        print("Generated outfit image successfully.")

        return data_uri, base64_data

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


    def _get_clothing_images(
        self,
        db: DataBaseService,
        selected_items: List[str]
    ) -> List[str]:
        images = []

        for item_key in selected_items:
            image_base64 = db.get_image_base64(
                bucket_name=BUCKET_NAME,
                image_key=item_key
            )
            images.append(image_base64)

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
    
