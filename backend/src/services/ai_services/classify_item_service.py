import uuid
from langchain.agents import create_agent
from common.config import GOOGLE_API_KEY
from langchain_google_genai import ChatGoogleGenerativeAI
from langchain.messages import HumanMessage, AIMessage
from models.clothing_item import ClothingItemAI, ClothingItem
from common.utils import image_to_data_uri
from services.database_service import DataBaseService


class ClassifyClothingItemService:

    def __init__(self, user_id: str, image_path: str):
        self.user_id = user_id
        self.image_path = image_path
        self.model = ChatGoogleGenerativeAI(
            model = "gemini-2.0-flash", 
            api_key = GOOGLE_API_KEY
        )

    def classify_clothing_item(self):
        try:
            llm_response: ClothingItemAI = self._obtain_llm_classification()
        
            clothing_item = ClothingItem(
                **llm_response.model_dump(),
                id = uuid.uuid4(),
                user_id = self.user_id,
                image_url = self.image_path
            )

            print(clothing_item)

            db = DataBaseService()
            db.insert_data(clothing_item)

            return clothing_item
        except Exception as e:
            print(f"Failed to insert clothing item {e}")
            raise
        


    def _obtain_llm_classification(self) -> ClothingItemAI:
        agent = create_agent(
            model=self.model,
            system_prompt="You are a helpful assistant",
            name="Clothing Items classifier",
            response_format=ClothingItemAI
        )

        image_data_uri = image_to_data_uri(self.image_path)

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

