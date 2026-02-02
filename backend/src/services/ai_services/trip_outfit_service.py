from typing import List
from langchain_google_genai import ChatGoogleGenerativeAI
from langchain.agents import create_agent
from langchain.messages import HumanMessage
from pydantic import BaseModel, Field

from common.config import GOOGLE_API_KEY, REASONING_LLM, BUCKET_NAME
from services.database_service import DataBaseService
from models.api import TripDay


class TripOutfitItem(BaseModel):
    clothing_item_id: str = Field(description="The UUID of the clothing item as string")
    reason: str = Field(description="Why this item was chosen for this day")


class DayOutfit(BaseModel):
    date: str = Field(description="The date for this outfit (YYYY-MM-DD)")
    day_of_week: str = Field(description="Day of the week (e.g. Monday)")
    title: str = Field(description="A catchy title for this day's outfit")
    description: str = Field(description="Brief description considering weather and occasion")
    items: List[TripOutfitItem] = Field(description="List of clothing items for this outfit")
    styling_tips: str = Field(description="Tips for wearing this outfit considering the weather")


class TripOutfitResponse(BaseModel):
    trip_summary: str = Field(description="Overall packing/styling advice for the trip")
    daily_outfits: List[DayOutfit] = Field(description="One outfit recommendation per day")


class TripOutfitService:
    def __init__(self, user_id: str):
        self.user_id = user_id
        self.db = DataBaseService()

    def generate_trip_outfits(self, city: str, occasion: str, days: List[TripDay]) -> dict:
        """
        Generates outfit recommendations for each day of a trip based on weather and occasion.
        """
        # 1. Fetch all user clothes
        clothes = self._get_all_clothes_metadata()
        
        if not clothes:
            return {"error": "No clothes found in wardrobe"}

        # 2. Call LLM to generate recommendations
        recommendations = self._get_llm_trip_recommendations(clothes, city, occasion, days)

        # 3. Enrich items with image URLs
        final_result = {
            "trip_summary": recommendations.trip_summary,
            "city": city,
            "occasion": occasion,
            "daily_outfits": []
        }
        
        for day_outfit in recommendations.daily_outfits:
            outfit_data = {
                "date": day_outfit.date,
                "day_of_week": day_outfit.day_of_week,
                "title": day_outfit.title,
                "description": day_outfit.description,
                "styling_tips": day_outfit.styling_tips,
                "items": []
            }
            
            # Enrich items with their original data (like image_url)
            for item in day_outfit.items:
                original_item = next((c for c in clothes if str(c["id"]) == item.clothing_item_id), None)
                if original_item:
                    try:
                        temp = self.db.supabase.storage.from_(BUCKET_NAME).create_signed_url(
                            original_item["image_url"],
                            3600  # 1 hour validity
                        )
                        signed_url = temp['signedURL']
                        
                        item_copy = original_item.copy()
                        item_copy["internal_image_url"] = original_item["image_url"]  # Keep internal path for try-on
                        item_copy["image_url"] = signed_url
                        item_copy["selection_reason"] = item.reason
                        outfit_data["items"].append(item_copy)
                    except Exception as e:
                        print(f"Error signing URL for item {original_item['id']}: {e}")
                        outfit_data["items"].append(original_item)
            
            final_result["daily_outfits"].append(outfit_data)

        return final_result

    def _get_all_clothes_metadata(self) -> List[dict]:
        """Fetch all clothes for the user from DB."""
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
            return data
        except Exception as e:
            print(f"Error fetching clothes: {e}")
            return []

    def _get_llm_trip_recommendations(
        self, 
        clothes: List[dict], 
        city: str, 
        occasion: str, 
        days: List[TripDay]
    ) -> TripOutfitResponse:
        model = ChatGoogleGenerativeAI(
            model=REASONING_LLM,
            api_key=GOOGLE_API_KEY
        )

        # Simplify clothes list for prompt
        clothes_summary = [
            {
                "id": str(c["id"]),
                "type": c.get("type"),
                "color": c.get("color"),
                "material": c.get("material"),
                "season": c.get("season"),
                "style": c.get("ai_attributes", {}).get("style") if c.get("ai_attributes") else None
            }
            for c in clothes
        ]

        # Format weather info
        weather_info = []
        for day in days:
            weather_info.append({
                "date": day.date,
                "day_of_week": day.day_of_week,
                "temp_max": day.temp_max,
                "temp_min": day.temp_min,
                "feels_like": day.feels_like,
                "conditions": day.conditions,
                "icon": day.icon
            })

        agent = create_agent(
            model=model,
            system_prompt=(
                "You are a personal travel stylist. "
                "Your goal is to create a COMPLETE outfit for EACH DAY of the user's trip. "
                "Consider the weather conditions, destination city culture, and occasion. "
                "Each outfit should be practical for the weather while matching the trip's purpose. "
                "Try to create variety across days - don't repeat the exact same outfits. "
                "However, you CAN reuse individual items across different days (like jeans or a versatile jacket). "
                "For each outfit, include: top, bottom (or dress), and appropriate footwear. "
                "Add accessories if weather requires (jacket for cold, etc.). "
                "CRITICAL: You must ONLY use items from the provided wardrobe metadata. Do NOT hallucinate items. "
                "Return strictly the structured JSON."
            ),
            name="Trip Outfit Planner",
            response_format=TripOutfitResponse
        )

        prompt = (
            f"The user is planning a trip to {city} for {occasion}.\n"
            f"Here is the weather forecast for each day:\n{weather_info}\n\n"
            f"Here is their wardrobe metadata:\n{clothes_summary}\n\n"
            f"Please generate one complete outfit for each of the {len(days)} days."
        )

        result = agent.invoke({"messages": [HumanMessage(content=prompt)]})
        
        return result["structured_response"]

