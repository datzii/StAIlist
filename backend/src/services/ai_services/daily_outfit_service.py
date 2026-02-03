
from datetime import date, datetime
from typing import List, Optional
from langchain_google_genai import ChatGoogleGenerativeAI
from langchain.agents import create_agent
from langchain.messages import HumanMessage
from pydantic import BaseModel, Field
import random

from common.config import GOOGLE_API_KEY, REASONING_LLM, BUCKET_NAME
from services.database_service import DataBaseService


def get_barcelona_weather() -> dict:
    """
    Returns mocked weather data for Barcelona.
    In production, this would call a real weather API.
    """
    # Mocked weather conditions based on season
    month = datetime.now().month
    
    # Winter (Dec, Jan, Feb)
    if month in [12, 1, 2]:
        conditions = [
            {"temp": 12, "condition": "cloudy", "description": "Partly cloudy, mild winter day"},
            {"temp": 10, "condition": "rainy", "description": "Light rain expected"},
            {"temp": 14, "condition": "sunny", "description": "Clear skies, pleasant winter day"},
        ]
    # Spring (Mar, Apr, May)
    elif month in [3, 4, 5]:
        conditions = [
            {"temp": 18, "condition": "sunny", "description": "Warm and sunny spring day"},
            {"temp": 16, "condition": "partly_cloudy", "description": "Mild with some clouds"},
            {"temp": 20, "condition": "sunny", "description": "Beautiful spring weather"},
        ]
    # Summer (Jun, Jul, Aug)
    elif month in [6, 7, 8]:
        conditions = [
            {"temp": 28, "condition": "sunny", "description": "Hot and sunny, typical summer day"},
            {"temp": 30, "condition": "sunny", "description": "Very warm, beach weather"},
            {"temp": 26, "condition": "partly_cloudy", "description": "Warm with light breeze"},
        ]
    # Autumn (Sep, Oct, Nov)
    else:
        conditions = [
            {"temp": 20, "condition": "sunny", "description": "Pleasant autumn day"},
            {"temp": 17, "condition": "cloudy", "description": "Overcast, cool temperatures"},
            {"temp": 15, "condition": "rainy", "description": "Chance of afternoon showers"},
        ]
    
    weather = random.choice(conditions)
    weather["city"] = "Barcelona"
    weather["temp_unit"] = "°C"
    return weather


class RecommendedOutfitItem(BaseModel):
    clothing_item_id: str = Field(description="The UUID of the clothing item as string")
    reason: str = Field(description="Why this item was chosen")

class DailyOutfitOfTheDay(BaseModel):
    title: str = Field(description="A catchy title for the outfit of the day")
    description: str = Field(description="A brief description considering the weather")
    items: List[RecommendedOutfitItem] = Field(description="List of clothing items in this outfit")

class DailyOutfitResponse(BaseModel):
    outfit: DailyOutfitOfTheDay = Field(description="The single outfit of the day recommendation")

class GenerateDailyOutfitService:
    def __init__(self, user_id: str):
        self.user_id = user_id
        self.db = DataBaseService()
        self.table = "daily_outfits"
        self.today = date.today().isoformat()

    def generate_daily_outfits(self, occasion: str = "daily inspiration") -> dict:
        """
        Generates 1 Outfit of the Day based on weather in Barcelona,
        stores it in `daily_outfits`, and returns a frontend-ready response.
        """
        try:
            daily = self._get_today_daily_outfit()
        except Exception as err:
            print(f"Error fetching daily outfit: {err}")
            daily = None

        if daily and daily["status"] == "completed":
            # Check if data is in new format (has 'outfit' key) and has weather inside outfits
            outfits_data = daily.get("outfits", {})
            has_new_format = outfits_data.get("outfit") is not None
            has_weather = outfits_data.get("weather") is not None
            
            if has_new_format and has_weather:
                print("DEBUG: Using cached OOTD with weather")
                return self._data_for_frontend(outfits_data, outfits_data.get("weather"))
            else:
                # Old format or missing weather - need to regenerate
                print("DEBUG: Old format detected or missing weather, regenerating OOTD...")
                self._delete_today_daily_outfit()
                daily = None

        if daily and daily["status"] == "computing":
            return {"status": "computing"}

        # Mark daily outfit as computing
        try:
            self.db.supabase.table(self.table).insert({
                "user_id": self.user_id,
                "outfit_date": self.today,
                "status": "computing"
            }).execute()
            print(f"DEBUG: Acquired lock for outfit generation on {self.today}")
        except Exception as e:
            # Someone else got the lock first (duplicate key error)
            error_message = str(e)
            if "23505" in error_message or "duplicate key" in error_message.lower():
                print(f"DEBUG: Another process is already generating outfit for {self.today}")
                # Fetch the current state and return it
                try:
                    daily = self._get_today_daily_outfit()
                    if daily:
                        if daily["status"] == "completed":
                            outfits_data = daily.get("outfits", {})
                            weather = outfits_data.get("weather")
                            if weather:
                                return self._data_for_frontend(outfits_data, weather)
                        # Still computing or pending
                        return {"status": daily.get("status", "computing")}
                except Exception as fetch_err:
                    print(f"Error fetching outfit after lock conflict: {fetch_err}")
                # Default to computing status if we can't fetch
                return {"status": "computing"}
            else:
                # Some other error - re-raise
                raise
        try:
            # Get weather for Barcelona
            weather = get_barcelona_weather()
            
            # Fetch all user clothes
            clothes = self._get_all_clothes_metadata()
            
            if not clothes:
                self._update_daily_outfit_status(self.today, "failed")
                return {"status": "failed", "recommendations": []}

            # Call LLM to generate 1 outfit of the day
            recommendation = self._get_daily_outfit_recommendation(clothes, weather)

            # Persist result in database (weather stored inside outfits JSON)
            outfits_with_weather = recommendation.model_dump()
            outfits_with_weather["weather"] = weather
            
            self._update_daily_outfit(
                outfit_date=self.today,
                status="completed",
                outfits=outfits_with_weather
            )

            return self._data_for_frontend(outfits_with_weather, weather)
        except Exception as e:
            print(f"Outfit of the Day generation failed: {e}")
            self._update_daily_outfit_status(self.today, "failed")
            return {"recommendations": []}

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

    def _get_daily_outfit_recommendation(self, clothes: List[dict], weather: dict) -> DailyOutfitResponse:
        """Generate a single Outfit of the Day based on current weather."""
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

        weather_info = (
            f"City: {weather['city']}\n"
            f"Temperature: {weather['temp']}{weather['temp_unit']}\n"
            f"Condition: {weather['condition']}\n"
            f"Description: {weather['description']}"
        )

        agent = create_agent(
            model=model,
            system_prompt="You are a personal stylist creating the perfect 'Outfit of the Day'. "
                          "Your goal is to create 1 PERFECT outfit from the user's wardrobe "
                          "that is appropriate for today's weather conditions. "
                          "Consider temperature, weather conditions, and style. "
                          "Choose items that are practical for the weather while still being stylish. "
                          "Ensure you include top and bottom (or dress), and optionally jacket/shoes/accessories. "
                          "CRITICAL: You must ONLY use items from the provided wardrobe metadata. Do NOT hallucinate items. "
                          "Return strictly the structured JSON.",
            name="Outfit of the Day",
            response_format=DailyOutfitResponse
        )

        prompt = (
            f"Today's weather:\n{weather_info}\n\n"
            f"User's wardrobe:\n{clothes_summary}\n\n"
            "Please create the perfect Outfit of the Day for this weather. "
            "Give it a catchy title and explain why it's perfect for today's conditions."
        )

        result = agent.invoke({"messages": [HumanMessage(content=prompt)]})
        
        return result["structured_response"]
    
    def _upsert_daily_outfit(self, outfit_date: str, status: str):
        self.db.supabase.table(self.table).upsert({
            "user_id": self.user_id,
            "outfit_date": outfit_date,
            "status": status
        }).execute()

    def _update_daily_outfit(self, outfit_date: str, status: str, outfits: dict):
        """Update daily outfit. Weather should be stored inside the outfits JSON."""
        update_data = {
            "status": status,
            "outfits": outfits
        }
            
        self.db.supabase.table(self.table).update(update_data) \
          .eq("user_id", self.user_id) \
          .eq("outfit_date", outfit_date) \
          .execute()
        
    def _update_daily_outfit_status(self, outfit_date: str, status: str):
        self.db.supabase.table(self.table).update({
            "status": status
        }).eq("user_id", self.user_id) \
          .eq("outfit_date", outfit_date) \
          .execute()

    def _get_today_daily_outfit(self) -> Optional[dict]:
        """Fetch today's daily outfit if it exists."""
        try:
            response = (
                self.db.supabase
                .table(self.table)
                .select("*")
                .eq("user_id", self.user_id)
                .eq("outfit_date", self.today)
                .maybe_single()
                .execute()
            )
            return response.data if response and response.data else None
        except Exception as e:
            print(f"Error fetching today's outfit: {e}")
            return None
    
    def _delete_today_daily_outfit(self):
        """Delete today's daily outfit to force regeneration."""
        self.db.supabase.table(self.table).delete() \
            .eq("user_id", self.user_id) \
            .eq("outfit_date", self.today) \
            .execute()
        print(f"DEBUG: Deleted old daily outfit for {self.today}")
    
    def _data_for_frontend(self, outfits: dict, weather: dict = None) -> dict:
        """Transform the stored outfit data into frontend-ready format."""
        clothes = self._get_all_clothes_metadata()

        # Handle the new single outfit structure
        rec = outfits.get("outfit")
        if not rec:
            return {"status": "completed", "recommendations": [], "weather": weather}

        outfit = {
            "title": rec["title"],
            "description": rec["description"],
            "items": []
        }

        for item in rec["items"]:
            original = next(
                (c for c in clothes if str(c["id"]) == item["clothing_item_id"]),
                None
            )
            if not original:
                continue

            try:
                signed = self.db.supabase.storage.from_(BUCKET_NAME).create_signed_url(
                    original["image_url"],
                    3600
                )
                item_copy = original.copy()
                item_copy["internal_image_url"] = original["image_url"]  # Keep internal path for try-on
                item_copy["image_url"] = signed["signedURL"]
                outfit["items"].append(item_copy)
            except Exception:
                outfit["items"].append(original)

        return {
            "status": "completed", 
            "recommendations": [outfit],  # Return as list for frontend compatibility
            "weather": weather
        }