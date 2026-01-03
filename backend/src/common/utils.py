import base64
from pathlib import Path
import os

def image_to_data_uri(filename: str) -> str:
    """
    Loads an image from backend/images and returns a base64 data URI
    """
    # Path to THIS file: backend/src/common/utils.py
    base_dir = Path(__file__).resolve().parent

    print(base_dir)
    # Navigate to backend/images
    image_path = base_dir / ".." / ".." / "images" / filename
    image_path = image_path.resolve()

    print(image_path)

    if not image_path.exists():
        raise FileNotFoundError(f"Image not found at: {image_path}")

    img_bytes = image_path.read_bytes()
    b64 = base64.b64encode(img_bytes).decode("utf-8")

    return b64