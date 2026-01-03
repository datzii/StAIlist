from langchain.agents import create_agent
from common.config import GOOGLE_API_KEY
from langchain_google_genai import ChatGoogleGenerativeAI
from langchain.messages import HumanMessage, AIMessage
from models.clothing_item import ClothingItemAI
from common.utils import image_to_data_uri

model = ChatGoogleGenerativeAI(
    model = "gemini-2.0-flash", 
    api_key = GOOGLE_API_KEY
)


agent = create_agent(
    model=model,
    system_prompt="You are a helpful assistant",
    name="Clothing Items classifier",
    response_format=ClothingItemAI
)

image_data_uri = image_to_data_uri("gemini_cropped_shoes.png")

result = agent.invoke(
    {
        "messages": [HumanMessage(content=[
            {"type": "text", "text": "Analyze this clothing item and extract structured attributes."},
            {"type": "image", "base64": image_data_uri, "mime_type": "image/png"}
        ])]
    }
)

response = result["structured_response"]
print(response)