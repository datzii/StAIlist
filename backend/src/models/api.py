from typing import List, Optional
from uuid import UUID
from fastapi import File, UploadFile
from pydantic import BaseModel

class APIClassifyClothingItem(BaseModel):
    user_id: str
    image_path: str


class APIGenerateOutfit(BaseModel):
    user_id: str
    selected_items: List[str]
    selected_item_ids: List[str]
    title: Optional[str] = None
    folder_id: Optional[str] = None

class APIRecommendOutfit(BaseModel):
    user_id: str
    occasion: str = "daily inspiration"
    selected_item_ids: Optional[List[str]] = []

class TripDay(BaseModel):
    date: str
    day_of_week: str
    temp_max: float
    temp_min: float
    feels_like: float
    conditions: str
    icon: str

class APITripOutfitRequest(BaseModel):
    user_id: str
    city: str
    occasion: str
    days: List[TripDay]

class APIUpdateClothingItem(BaseModel):
    type: str
    color: str
    season: str
    material: str

class APIUserLogin(BaseModel):
    email: str
    password: str

class APIUserRegister(BaseModel):
    email: str
    password: str
    display_name: str
    styles: Optional[List[str]] = []

class APIGoogleAuth(BaseModel):
    id_token: Optional[str] = None
    access_token: Optional[str] = None
    email: str
    display_name: str

class APIGoogleRegister(BaseModel):
    id_token: Optional[str] = None
    access_token: Optional[str] = None
    email: str
    display_name: str
    styles: Optional[List[str]] = []

# --- OUTFIT FOLDER MODELS ---
class APICreateFolder(BaseModel):
    user_id: str
    name: str
    is_favorites: bool = False

class APIUpdateFolder(BaseModel):
    name: Optional[str] = None

class APIUpdateOutfit(BaseModel):
    title: Optional[str] = None
    folder_id: Optional[str] = None
    is_favorite: Optional[bool] = None