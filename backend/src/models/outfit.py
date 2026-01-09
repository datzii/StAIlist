from datetime import datetime, timezone

from pydantic import BaseModel
from realtime import Field
from uuid import UUID, uuid4


class AIOutfit(BaseModel):
    occasion: str
    weather_context: str

class Outfit(AIOutfit):
    id: UUID = Field(default_factory=uuid4)
    user_id: UUID
    image_url: str
    created_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))

class OutfitItem(BaseModel):
    outfit_id: UUID
    clothing_item_id: UUID
    created_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))