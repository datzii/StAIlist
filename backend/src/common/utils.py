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
