from fastapi import FastAPI
from models.api import APIAddAvatar, APIClassifyClothingItem, APIGenerateOutfit
from services.ai_services.add_clothes_service import ClassifyClothingItemService
from services.ai_services.add_avatar_service import AddAvatarService
import uvicorn

from services.ai_services.generate_outfit_service import GenerateOutfitService

app = FastAPI(
    title="AI-Wardrobe backend API",
    version="1.0.0"
)

@app.get("/")
async def healthcheck():
    return {"status": "up", "took_ms": "1ms"}


@app.post("/clothes/add")
async def classify_clothing_item(payload: APIClassifyClothingItem):
    """
    Classify a clothing item from an image path and return structured attributes.
    """
    # TODO: IMAGES NOT FROM LOCAL. WILL BE SEND VIA API AS BASE64 OR URL
    service = ClassifyClothingItemService(
        user_id=payload.user_id,              # ideally extracted from auth later
        image_path=payload.image_path
    )

    clothing_item = service.classify_clothing_item()

    return clothing_item

# @app.post("/clothes/all")
# async def get_all_clothing_items():
#     pass

@app.post("/avatars/add")
async def add_avatar(payload: APIAddAvatar):

    # TODO: IMAGES NOT FROM LOCAL. WILL BE SEND VIA API AS BASE64 OR URL

    service = AddAvatarService(
        user_id=payload.user_id,
        image_path=payload.image_path
    )

    return service.add_avatar()

@app.post("/outfit/generate")
async def generate_outfit(payload: APIGenerateOutfit):
    service = GenerateOutfitService(user_id=payload.user_id)
    url = service.generate_outfit(payload.selected_items)
    return url

# @app.post("outfit/all")
# async def get_all_outfits():
#     pass

if __name__ == "__main__":
    uvicorn.run(
        "main:app",       
        host="0.0.0.0",
        port=8000      
    )
