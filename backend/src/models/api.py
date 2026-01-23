from typing import List
from uuid import UUID
from fastapi import File, UploadFile
from pydantic import BaseModel

class APIClassifyClothingItem(BaseModel):
    user_id: str
    image_path: str


class APIGenerateOutfit(BaseModel):
    user_id: str
    selected_items: List[str]

class APIUpdateClothingItem(BaseModel):
    type: str
    color: str
    season: str
    material: str