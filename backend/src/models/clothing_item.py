from enum import Enum
from typing import Dict, Any
from uuid import UUID, uuid4
from pydantic import BaseModel, Field

class ClothingType(str, Enum):
    shirt = "shirt"
    pants = "pants"
    jacket = "jacket"
    dress = "dress"
    shoes = "shoes"
    accessory = "accessory"
    hoodie = "hoodie"
    skirt = "skirt"
    shorts = "shorts"
    

class Season(str, Enum):
    summer = "summer"
    winter = "winter"
    spring = "spring"
    autumn = "autumn"
    all_season = "all_season"


class AIAttributes(BaseModel):
    style: str = Field(description="Style of the clothing item, e.g. casual, formal")
    fit: str = Field(description="Fit of the item, e.g. slim, regular, oversized")
    formality: str = Field(description="Formality level, e.g. low, medium, high")
    pattern: str | None = Field(default=None, description="Pattern if visible")
    confidence_score: float = Field(
        description="Confidence score of the AI classification between 0 and 1",
        ge=0,
        le=1,
    )


class ClothingItemAI(BaseModel):
    type: ClothingType
    color: str
    material: str
    season: Season
    ai_attributes: AIAttributes


class ClothingItem(ClothingItemAI):
    id: UUID = Field(default_factory=uuid4)
    user_id: UUID
    image_url: str