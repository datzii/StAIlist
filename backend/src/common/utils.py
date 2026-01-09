import base64
import os
from pathlib import Path


def image_to_data_uri(filename: str) -> str:
    """
    Loads an image from backend/images and returns a base64 data URI
    """
    # Path to THIS file: backend/src/common/utils.py
    base_dir = Path(__file__).resolve().parent

    print(base_dir)
    # Navigate to backend/images
    image_path = base_dir / ".." / ".." / ".." / "images" / filename
    image_path = image_path.resolve()

    print(image_path)

    if not image_path.exists():
        raise FileNotFoundError(f"Image not found at: {image_path}")

    img_bytes = image_path.read_bytes()
    b64 = base64.b64encode(img_bytes).decode("utf-8")

    return b64

def uri_to_image(data_uri: str, output_filename: str) -> None:
    """
    Saves a base64 data URI as an image in backend/images
    """
    # Path to THIS file: backend/src/common/utils.py
    base_dir = Path(__file__).resolve().parent

    # Navigate to backend/images
    image_path = base_dir / ".." / ".." / ".." / "images" / output_filename
    image_path = image_path.resolve()

    header, base64_data = data_uri.split(",", 1)  # split off the prefix
    img_bytes = base64.b64decode(base64_data)

    with open(image_path, "wb") as img_file:
        img_file.write(img_bytes)

    return base64_data