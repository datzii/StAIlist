
from datetime import date
from typing import List, Optional
from langchain_google_genai import ChatGoogleGenerativeAI
from langchain.agents import create_agent
from langchain.messages import HumanMessage
from pydantic import BaseModel, Field

from common.config import GOOGLE_API_KEY, REASONING_LLM, BUCKET_NAME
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

class GenerateDailyOutfitService:
    def __init__(self, user_id: str):
        self.user_id = user_id
        self.db = DataBaseService()
        self.table = "daily_outfits"
        self.today = date.today().isoformat()

    def generate_daily_outfits(self, occasion: str = "daily inspiration") -> dict:
        """
        Generates 3 outfit recommendations, stores them in `daily_outfits`,
        and returns a frontend-ready response.
        """
        try:
            daily = self._get_today_daily_outfit()
        except Exception as err:
            daily = None
            print("No daily data yet: ", err)

        if daily and daily["status"]=="completed":
            return self._data_for_frontend(daily["outfits"])

        if daily and daily["status"] == "computing":
            return {"status": "computing"}

        # Mark daily outfit as computing
        self._upsert_daily_outfit(
            outfit_date=self.today,
            status="computing"
        )
        try:
            # Fetch all user clothes
            clothes = self._get_all_clothes_metadata()
            
            if not clothes:
                self._update_daily_outfit_status(self.today, "failed")
                return {"status": "failed", "recommendations": []}

            # Call LLM to generate recommendations
            recommendations = self._get_llm_recommendations(clothes, occasion)

            # Persist result in database
            self._update_daily_outfit(
                outfit_date=self.today,
                status="completed",
                outfits=recommendations.model_dump()
            )

            return self._data_for_frontend(recommendations.model_dump())
        except Exception as e:
            print(f"Outfit recommendation failed: {e}")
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
    
    def _upsert_daily_outfit(self, outfit_date: str, status: str):
        self.db.supabase.table(self.table).upsert({
            "user_id": self.user_id,
            "outfit_date": outfit_date,
            "status": status
        }).execute()

    def _update_daily_outfit(self, outfit_date: str, status: str, outfits: dict):
        self.db.supabase.table(self.table).update({
            "status": status,
            "outfits": outfits
        }).eq("user_id", self.user_id) \
          .eq("outfit_date", outfit_date) \
          .execute()
        
    def _update_daily_outfit_status(self, outfit_date: str, status: str):
        self.db.supabase.table(self.table).update({
            "status": status
        }).eq("user_id", self.user_id) \
          .eq("outfit_date", outfit_date) \
          .execute()

    def _get_today_daily_outfit(self) -> Optional[dict]:
        response = (
            self.db.supabase
            .table(self.table)
            .select("*")
            .eq("user_id", self.user_id)
            .eq("outfit_date", self.today)
            .maybe_single()
            .execute()
        )
        return response.data
    
    def _data_for_frontend(self, outfits: dict) -> dict:
        clothes = self._get_all_clothes_metadata()

        data = []

        for rec in outfits["recommendations"]:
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
                    item_copy["image_url"] = signed["signedURL"]
                    outfit["items"].append(item_copy)
                except Exception:
                    outfit["items"].append(original)

            data.append(outfit)

        return {"status": "completed", "recommendations": data}