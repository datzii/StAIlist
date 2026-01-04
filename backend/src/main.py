from fastapi import FastAPI
from models.api import APIAddAvatar, APIClassifyClothingItem
from services.ai_services.add_clothes_service import ClassifyClothingItemService
from services.ai_services.add_avatar_service import AddAvatarService
import uvicorn

app = FastAPI(
    title="AI-Wardrobe backend API",
    version="1.0.0"
)

@app.get("/")
async def healthcheck():
    return {"status": "up", "took_ms": "1ms"}


@app.post("/add_clothing_item")
async def classify_clothing_item(payload: APIClassifyClothingItem):
    """
    Classify a clothing item from an image path and return structured attributes.
    """

    service = ClassifyClothingItemService(
        user_id=payload.user_id,              # ideally extracted from auth later
        image_path=payload.image_path
    )

    clothing_item = service.classify_clothing_item()

    return clothing_item

@app.post("/add_avatar")
async def add_avatar(payload: APIAddAvatar):

    service = AddAvatarService(
        user_id=payload.user_id,
        image_path=payload.image_path
    )

    return service.add_avatar()


if __name__ == "__main__":
    uvicorn.run(
        "main:app",       
        host="0.0.0.0",
        port=8000      
    )
