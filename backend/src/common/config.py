import os

IMAGE_BUCKET = "AI-Wardrobe image storage"
IMAGE_GENERATOR_LLM = os.environ.get('IMAGE_GENERATOR_LLM', "gemini-2.5-flash-image")
REASONING_LLM = os.environ.get('REASONING_LLM', "gemini-2.5-flash")
BUCKET_NAME = "AI-Wardrobe image storage"

GOOGLE_API_KEY = os.environ.get('GOOGLE_API_KEY', 'AIzaSyBDb9D_nMQIOWqqF3VdtROOXElFOiW6dnU')
SUPABASE_URL = os.environ.get('SUPABASE_URL', 'https://asxbygrwaadnplwsqrlr.supabase.co/')
SUPABASE_SERVICE_KEY = os.environ.get('SUPABASE_SERVICE_KEY', 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFzeGJ5Z3J3YWFkbnBsd3NxcmxyIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc2NzUzNjY2OCwiZXhwIjoyMDgzMTEyNjY4fQ.79D7iePrv5R7Ut5RfwH5DxALZJapVCVyHHsHaDiJ_oc')