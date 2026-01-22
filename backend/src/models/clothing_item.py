from enum import Enum
from typing import Literal
from uuid import UUID, uuid4
from pydantic import BaseModel, Field

# Expanded clothing types
class ClothingType(str, Enum):
    shirt = "shirt"
    t_shirt = "t-shirt"
    pants = "pants"
    jeans = "jeans"
    jacket = "jacket"
    coat = "coat"
    dress = "dress"
    skirt = "skirt"
    shorts = "shorts"
    hoodie = "hoodie"
    sweater = "sweater"
    shoes = "shoes"
    boots = "boots"
    sandals = "sandals"
    accessory = "accessory"
    hat = "hat"
    scarf = "scarf"
    gloves = "gloves"
    socks = "socks"
    belt = "belt"
    bag = "bag"

# Seasons remain the same
class Season(str, Enum):
    summer = "summer"
    winter = "winter"
    spring = "spring"
    autumn = "autumn"
    all_season = "all_season"

# Predefined materials
MaterialType = Literal[
    "cotton",
    "wool",
    "polyester",
    "leather",
    "denim",
    "silk",
    "linen",
    "nylon",
    "rayon",
    "spandex",
    "fleece",
    "velvet"
]

# Predefined colors
ColorType = Literal[
    "white",
    "black",
    "gray",
    "red",
    "blue",
    "green",
    "yellow",
    "orange",
    "purple",
    "pink",
    "brown",
    "beige",
    "navy",
    "olive",
    "maroon",
    "teal"
]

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
    color: ColorType
    material: MaterialType
    season: Season
    ai_attributes: AIAttributes

class ClothingItem(ClothingItemAI):
    id: UUID = Field(default_factory=uuid4)
    user_id: UUID
    image_url: str
