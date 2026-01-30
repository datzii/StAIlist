import base64
import os
import io
from pathlib import Path
from PIL import Image, ImageOps


def pil_to_base64(img: Image.Image) -> str:
    """
    Convert PIL Image to base64 PNG (no data URI prefix)
    """
    buffer = io.BytesIO()
    img.save(buffer, format="PNG")
    return base64.b64encode(buffer.getvalue()).decode("utf-8")


def base64_to_pil(data_uri: str) -> Image.Image:
    """
    Convert data URI or raw base64 to PIL Image
    """
    if "," in data_uri:
        _, data_uri = data_uri.split(",", 1)

    img_bytes = base64.b64decode(data_uri)
    img = Image.open(io.BytesIO(img_bytes))
    img = ImageOps.exif_transpose(img)
    return img.convert("RGBA")


def pil_to_bytes(img: Image.Image) -> bytes:
    """
    Convert PIL Image to raw PNG bytes
    """
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    return buf.getvalue()



def image_to_data_uri(filename: str) -> str:
    """
    Loads an image from backend/images (or absolute path) and returns a base64 data URI
    Auto-converts to PNG for LLM compatibility.
    """
    # Path to THIS file: backend/src/common/utils.py
    base_dir = Path(__file__).resolve().parent

    print(base_dir)
    # Navigate to backend/images
    # If filename is absolute, this returns filename (ignoring base)
    image_path = base_dir / ".." / ".." / filename
    image_path = image_path.resolve()

    print(image_path)

    if not image_path.exists():
        raise FileNotFoundError(f"Image not found at: {image_path}")

    try:
        # Open image and convert to PNG to ensure compatibility with LLM
        with Image.open(image_path) as img:
            # Fix orientation (exif rotation)
            img = ImageOps.exif_transpose(img)
            
            # Convert CMYK/P to RGB/RGBA so we can save as PNG
            if img.mode not in ("RGB", "RGBA"):
                img = img.convert("RGBA")
                
            img_byte_arr = io.BytesIO()
            img.save(img_byte_arr, format='PNG')
            img_bytes = img_byte_arr.getvalue()
    except Exception as e:
        print(f"Warning: Failed to convert image {image_path}. Error: {e}")
        # Fallback to raw bytes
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
    image_path = base_dir / ".." / ".." / output_filename
    image_path = image_path.resolve()
    print(image_path)

    header, base64_data = data_uri.split(",", 1)  # split off the prefix
    img_bytes = base64.b64decode(base64_data)

    with open(image_path, "wb") as img_file:
        img_file.write(img_bytes)

    return base64_data