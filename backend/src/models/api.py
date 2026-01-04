from uuid import UUID
from pydantic import BaseModel

class APIClassifyClothingItem(BaseModel):
    user_id: UUID
    image_path: str

class APIAddAvatar(BaseModel):
    user_id: UUID
    avatar_image_path: str