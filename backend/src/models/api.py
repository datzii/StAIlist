from typing import List
from uuid import UUID
from pydantic import BaseModel

class APIClassifyClothingItem(BaseModel):
    user_id: UUID
    image_path: str

class APIAddAvatar(BaseModel):
    user_id: UUID
    image_path: str

class APIGenerateOutfit(BaseModel):
    user_id: UUID
    selected_items: List[str]