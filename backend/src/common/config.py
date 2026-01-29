import os

IMAGE_BUCKET = "AI-Wardrobe image storage"
IMAGE_GENERATOR_LLM = os.environ.get('IMAGE_GENERATOR_LLM', "gemini-2.5-flash-image")
REASONING_LLM = os.environ.get('REASONING_LLM', "gemini-2.5-flash")
BUCKET_NAME = "AI-Wardrobe image storage"

GOOGLE_API_KEY = os.environ.get('GOOGLE_API_KEY', '')
SUPABASE_URL = os.environ.get('SUPABASE_URL', '')
SUPABASE_SERVICE_KEY = os.environ.get('SUPABASE_SERVICE_KEY', '')