import asyncio
from dotenv import load_dotenv

load_dotenv()

from fastapi import BackgroundTasks, FastAPI, File, Form, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from models.api import APIGenerateOutfit, APIGoogleAuth, APIGoogleRegister, APIUpdateClothingItem, APIUserLogin, APIUserRegister, APIUserRegister, APIRecommendOutfit, APITripOutfitRequest, APICreateFolder, APIUpdateFolder, APIUpdateOutfit 
from services.ai_services.add_clothes_service import ClassifyClothingItemService
from services.ai_services.add_avatar_service import AddAvatarService
from services.ai_services.daily_outfit_service import GenerateDailyOutfitService
import uvicorn
from services.ai_services.generate_outfit_service import GenerateOutfitService
from services.ai_services.recommend_outfit_service import RecommendOutfitService
from services.ai_services.trip_outfit_service import TripOutfitService
from services.auth_service import AuthService
from services.get_avatar_service import GetAvatarService
from services.get_clothes_service import GetClothesService
from services.get_outfits_service import OutfitsService

app = FastAPI(
    title="AI-Wardrobe backend API",
    version="1.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "*",  # Flutter Web
    ],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.get("/")
async def healthcheck():
    return {"status": "up", "took_ms": "1ms"}

@app.post("/auth/login")
async def login(payload: APIUserLogin):
    service = AuthService()
    return service.login(payload)

@app.post("/auth/register")
async def register(payload: APIUserRegister):
    service = AuthService()
    return service.register(payload)

@app.post("/auth/google/login")
async def google_auth(payload: APIGoogleAuth):
    """
    Authenticate or register user with Google ID token
    """
    service = AuthService()
    return service.google_auth(payload)

@app.post("/auth/google/register")
async def google_register(payload: APIGoogleRegister):
    """
    Complete registration for new Google users with additional info
    """
    service = AuthService()
    return service.google_register(payload)

@app.post("/clothes/add")
async def classify_clothing_item(user_id: str = Form(...), image: UploadFile = File(...)):
    """
    Classify a clothing item from an image path and return structured attributes.
    """
    # TODO: IMAGES VIA LIST
    service = ClassifyClothingItemService(
        user_id=user_id,
        image=image
    )
    clothing_item = await service.classify_clothing_item()
    return clothing_item

@app.get("/clothes/all/{user_id}")
async def get_all_clothing_items(user_id: str):
    service = GetClothesService(user_id=user_id)
    clothes = service.get_all_clothes()
    return clothes

@app.put("/clothes/update/{user_id}/{clothing_item_id}")
async def update_clothing_item(user_id: str, clothing_item_id: str, payload: APIUpdateClothingItem):
    service = GetClothesService(user_id=user_id)
    updated_item = service.update_clothing_item(clothing_item_id, payload)
    return updated_item

@app.delete("/clothes/delete/{user_id}/{clothing_item_id}")
async def delete_clothing_item(user_id: str, clothing_item_id: str):
    service = GetClothesService(user_id=user_id)
    service.delete_clothing_item(clothing_item_id)
    return {"status": "deleted"}

@app.post("/avatars/add")
async def add_avatar(user_id: str = Form(...), image: UploadFile = File(...)):
    print("Adding avatar for user:", user_id)

    service = AddAvatarService(
        user_id=user_id,
        image=image
    )
    data = await service.add_avatar()
    return data

@app.get("/avatars/get/{user_id}")
async def get_avatar(user_id: str):
    service = GetAvatarService(user_id=user_id)
    url = service.get_avatar()
    return url

@app.post("/outfit/generate")
async def generate_outfit(payload: APIGenerateOutfit):
    print("Generating outfit for user:", payload.user_id)
    print("Selected items:", payload.selected_items)
    service = GenerateOutfitService(user_id=payload.user_id)
    data = service.generate_outfit(
        payload.selected_items, 
        payload.selected_item_ids,
        title=payload.title,
        folder_id=payload.folder_id
    )
    return data

@app.get("/outfit/all/{user_id}")
async def get_all_outfits(user_id: str):
    service = OutfitsService(user_id=user_id)
    outfits = service.get_all_outfits()
    return outfits

@app.put("/outfit/update/{user_id}/{outfit_id}")
async def update_outfit(user_id: str, outfit_id: str, payload: APIUpdateOutfit):
    service = OutfitsService(user_id=user_id)
    updated = service.update_outfit(
        outfit_id,
        title=payload.title,
        folder_id=payload.folder_id,
        is_favorite=payload.is_favorite
    )
    return updated

@app.delete("/outfit/delete/{user_id}/{outfit_id}")
async def delete_outfit(user_id: str, outfit_id: str):
    service = OutfitsService(user_id=user_id)
    service.delete_outfit(outfit_id)
    return {"status": "deleted"}

# --- OUTFIT FOLDERS ---

@app.get("/outfit/folders/{user_id}")
async def get_all_folders(user_id: str):
    service = OutfitsService(user_id=user_id)
    folders = service.get_all_folders()
    return folders

@app.post("/outfit/folders/create")
async def create_folder(payload: APICreateFolder):
    service = OutfitsService(user_id=payload.user_id)
    folder = service.create_folder(name=payload.name, is_favorites=payload.is_favorites)
    return folder

@app.put("/outfit/folders/update/{user_id}/{folder_id}")
async def update_folder(user_id: str, folder_id: str, payload: APIUpdateFolder):
    service = OutfitsService(user_id=user_id)
    updated = service.update_folder(folder_id, name=payload.name)
    return updated

@app.delete("/outfit/folders/delete/{user_id}/{folder_id}")
async def delete_folder(user_id: str, folder_id: str):
    service = OutfitsService(user_id=user_id)
    service.delete_folder(folder_id)
    return {"status": "deleted"}

@app.post("/outfit/daily/generate/{user_id}")
async def recommend_outfit(user_id: str, background_tasks: BackgroundTasks):
    def sync_task():
        service = GenerateDailyOutfitService(user_id=user_id)
        return service.generate_daily_outfits()

    loop = asyncio.get_event_loop()
    recommendations = await loop.run_in_executor(None, sync_task)
    return recommendations

@app.post("/outfit/recommend")
async def recommend_outfit(payload: APIRecommendOutfit):
    service = RecommendOutfitService(user_id=payload.user_id)
    recommendations = service.recommend_outfits(occasion=payload.occasion)
    return recommendations

@app.post("/outfit/trip")
async def generate_trip_outfits(payload: APITripOutfitRequest):
    """
    Generate outfit recommendations for each day of a trip based on weather and occasion.
    """
    print(f"Generating trip outfits for user: {payload.user_id}")
    print(f"City: {payload.city}, Occasion: {payload.occasion}, Days: {len(payload.days)}")
    service = TripOutfitService(user_id=payload.user_id)
    result = service.generate_trip_outfits(
        city=payload.city,
        occasion=payload.occasion,
        days=payload.days
    )
    return result


if __name__ == "__main__":
    uvicorn.run(
        "main:app",       
        host="0.0.0.0",
        port=8000      
    )
