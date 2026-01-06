import base64
from pathlib import Path
from typing import List
from uuid import UUID

from common.config import BUCKET_NAME, GOOGLE_API_KEY, IMAGE_GENERATOR_LLM
from common.utils import uri_to_image
from langchain.agents import create_agent
from langchain.messages import AIMessage, HumanMessage
from langchain_google_genai import ChatGoogleGenerativeAI
from services.database_service import DataBaseService


class GenerateOutfitService:
    def __init__(self, user_id: UUID):
        self.user_id = user_id

    def generate_outfit(self, selected_items: List[str]) -> str:
        db = DataBaseService()
        clothes = self._get_images(db, selected_items)
        avatar = self._get_avatar_image(db)

        data = self._get_agent_generated_outfit(clothes, avatar)

        url = db.upload_image_from_uri(data, f"outfits/{self.user_id}")

        # TODO: UPDATE DATABASE WITH OUTFIT RECORD
        
        return url

    def _get_agent_generated_outfit(self, clothes: List[str], avatar: str) -> str:

        agent = self._generate_outfit_agent()

        result = agent.invoke(
            self._generate_invocation_message(clothes, avatar)
        )

        ai_message = result["messages"][-1]
        if len(ai_message.content) < 2:
            data_uri = ai_message.content[0]['image_url']['url']  # Adjust based on actual response structure
        else:
            data_uri = ai_message.content[1]['image_url']['url']
        if not isinstance(data_uri, str):
            raise ValueError("data_uri is not a string")

        # FOR DEBUGGING PURPOSES
        # TODO: DELETE IN THE FUTURE
        uri_to_image(data_uri, "outfit.png")

        return data_uri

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

    def _generate_outfit_agent(self):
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
    
