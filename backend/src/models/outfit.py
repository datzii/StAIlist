from enum import Enum
from typing import List, Literal, Optional
from uuid import UUID, uuid4
from datetime import datetime, timezone
from pydantic import BaseModel, Field

# --- OCCASIONS ---
class Occasion(str, Enum):
    casual = "casual"
    formal = "formal"
    business = "business"
    party = "party"
    workout = "workout"
    beach = "beach"
    sleepwear = "sleepwear"
    travel = "travel"
    date = "date"
    wedding = "wedding"

# --- WEATHER CONTEXT ---
class WeatherContext(str, Enum):
    sunny = "sunny"
    rainy = "rainy"
    snowy = "snowy"
    windy = "windy"
    cloudy = "cloudy"
    hot = "hot"
    cold = "cold"
    mild = "mild"

# --- OUTFIT FOLDER MODEL ---
class OutfitFolder(BaseModel):
    id: UUID = Field(default_factory=uuid4)
    user_id: UUID
    name: str
    is_favorites: bool = False
    created_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))

# --- OUTFIT MODELS ---
class AIOutfit(BaseModel):
    occasion: Occasion
    weather_context: WeatherContext

class Outfit(AIOutfit):
    id: UUID = Field(default_factory=uuid4)
    user_id: UUID
    title: Optional[str] = None
    image_url: str
    folder_id: Optional[UUID] = None
    is_favorite: bool = False
    created_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
    clothing_items: List[str]

class OutfitItem(BaseModel):
    outfit_id: UUID
    clothing_item_id: UUID
    created_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
