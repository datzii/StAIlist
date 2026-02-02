
from typing import List, Optional
from langchain_google_genai import ChatGoogleGenerativeAI
from langchain.agents import create_agent
from langchain.messages import HumanMessage
from pydantic import BaseModel, Field

from common.config import GOOGLE_API_KEY, REASONING_LLM
from services.database_service import DataBaseService

class RecommendedOutfitItem(BaseModel):
    clothing_item_id: str = Field(description="The UUID of the clothing item as string")
    reason: str = Field(description="Why this item was chosen")

class RecommendedOutfit(BaseModel):
    title: str = Field(description="A catchy title for the outfit (e.g. 'Office Chic', 'Casual Sunday')")
    description: str = Field(description="A brief description of the vibe and when to wear it")
    items: List[RecommendedOutfitItem] = Field(description="List of clothing items in this outfit")

class RecommendationResponse(BaseModel):
    recommendations: List[RecommendedOutfit] = Field(description="List of 3 recommended outfits")

class RecommendOutfitService:
    def __init__(self, user_id: str):
        self.user_id = user_id
        self.db = DataBaseService()



    def recommend_outfits(self, occasion: str = "daily inspiration") -> dict:
        """
        Generates 3 outfit recommendations based on the user's wardrobe and the occasion.
        """
        # 1. Fetch all user clothes
        clothes = self._get_all_clothes_metadata()
        
        if not clothes:
            return []

        # 2. Call LLM to generate recommendations
        recommendations = self._get_llm_recommendations(clothes, occasion)

        # 3. Format response with full clothing details if needed, 
        #    but for now we return the structure the frontend expects.
        #    We might need to merge back the image_urls or other details.
        
        from common.config import BUCKET_NAME

        final_result = []
        for rec in recommendations.recommendations:
            outfit_data = {
                "title": rec.title,
                "description": rec.description,
                "items": []
            }
            
            # Enrich items with their original data (like image_url)
            for item in rec.items:
                original_item = next((c for c in clothes if str(c["id"]) == item.clothing_item_id), None)
                if original_item:
                    # Generate signed URL for the image
                    try:
                        temp = self.db.supabase.storage.from_(BUCKET_NAME).create_signed_url(
                            original_item["image_url"],
                            3600 # 1 hour validity
                        )
                        signed_url = temp['signedURL']
                        
                        # Create a copy to not mutate the original cached list if we keep it later
                        item_copy = original_item.copy()
                        item_copy["internal_image_url"] = original_item["image_url"]  # Keep internal path for try-on
                        item_copy["image_url"] = signed_url
                        outfit_data["items"].append(item_copy)
                    except Exception as e:
                        print(f"Error signing URL for item {original_item['id']}: {e}")
                        # Fallback to original (though it won't load on frontend)
                        outfit_data["items"].append(original_item)
            
            final_result.append(outfit_data)

        return {"recommendations": final_result}

    def _get_all_clothes_metadata(self) -> List[dict]:
        """Fetch all clothes for the user from DB."""
        # Using existing functionality from GetClothesService logic essentially
        try:
            print(f"DEBUG: Fetching clothes for user_id: {self.user_id}")
            response = (
                self.db.supabase
                .table("clothing_items")
                .select("*")
                .eq("user_id", self.user_id)
                .execute()
            )
            data = response.data or []
            print(f"DEBUG: Found {len(data)} items")
            if data:
                unique_users = set(item.get('user_id') for item in data)
                print(f"DEBUG: Items belong to users: {unique_users}")
            return data
        except Exception as e:
            print(f"Error fetching clothes: {e}")
            return []

    def _get_llm_recommendations(self, clothes: List[dict], occasion: str) -> RecommendationResponse:
        model = ChatGoogleGenerativeAI(
            model=REASONING_LLM,
            api_key=GOOGLE_API_KEY
        )

        # Simplify clothes list for prompt to save tokens
        clothes_summary = [
            {
                "id": str(c["id"]),
                "type": c.get("type"),
                "color": c.get("color"),
                "material": c.get("material"),
                "season": c.get("season"),
                "style": c.get("ai_attributes", {}).get("style")
            }
            for c in clothes
        ]

        agent = create_agent(
            model=model,
            system_prompt="You are a personal stylist. "
                          "Your goal is to create 3 DISTINCT and STYLISH outfits from the user's available wardrobe. "
                          "Choose items that color-coordinate and match the requested occasion. "
                          "Ensure you include top and bottom (or dress), and optionally shoes/accessories. "
                          "Do not reuse the exact same combination. "
                          "CRITICAL: You must ONLY use items from the provided wardrobe metadata. Do NOT hallucinate items."
                          "Return strictly the structured JSON.",
            name="Outfit Recommender",
            response_format=RecommendationResponse
        )

        prompt = f"The user wants recommendations for: '{occasion}'.\n" \
                 f"Here is their wardrobe metadata:\n{clothes_summary}\n" \
                 "Please generate 3 full outfits."

        result = agent.invoke({"messages": [HumanMessage(content=prompt)]})
        
        return result["structured_response"]
