# AI-Wardrobe — Backend

Lightweight backend API for the AI-Wardrobe project. Provides an endpoint to classify clothing items from images using a GenAI model and persists results to Supabase.

## Repository layout

- `backend/src/main.py` — FastAPI app and entrypoint
- `backend/src/common/config.py` — environment-backed config values
- `backend/src/common/utils.py` — helper utilities (e.g., image -> data URI)
- `backend/src/models/` — Pydantic models (`clothing_item.py`, `api.py`)
- `backend/src/services/` — service layer (AI + database)

## Requirements

- Python 3.10+
- See `requirements.txt` for exact packages used (FastAPI, uvicorn, supabase, langchain, etc.)

Install dependencies:

```bash
python -m pip install -r requirements.txt
```

## Environment

The service reads runtime secrets from environment variables. Set these before running the app:

- `GOOGLE_API_KEY` — API key for Google generative models (required for `ChatGoogleGenerativeAI`)
- `SUPABASE_URL` — Supabase project URL (defaults are present in `backend/src/common/config.py`)
- `SUPABASE_SERVICE_KEY` — Supabase service role key (sensitive; prefer using env var)

Example (Linux/macOS):

```bash
export GOOGLE_API_KEY="your-google-api-key"
export SUPABASE_URL="https://your-project.supabase.co"
export SUPABASE_SERVICE_KEY="your-service-key"
```

Note: `backend/src/common/config.py` provides fallback default values for `SUPABASE_URL` and `SUPABASE_SERVICE_KEY` for local development, but storing service keys in code is insecure—replace defaults with environment variables for any real deployment.

## Run the API

Recommended (from repository root):

```bash
cd backend/src
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

Or run directly:

```bash
python main.py
```

If you prefer to run from repo root without changing directory, make sure `backend/src` is on `PYTHONPATH`:

```bash
PYTHONPATH=backend/src uvicorn main:app --reload
```

## API

Healthcheck

- GET `/` — returns service health

Classify clothing item

- POST `/classify_clothing_item`
- Body (JSON):

```json
{
  "user_id": "00000000-0000-0000-0000-000000000000",
  "image_path": "/absolute/or/relative/path/to/image.png"
}
```

Example using `curl`:

```bash
curl -X POST http://127.0.0.1:8000/classify_clothing_item \
  -H "Content-Type: application/json" \
  -d '{"user_id":"00000000-0000-0000-0000-000000000000","image_path":"/tmp/item.png"}'
```

Response: the endpoint returns a Pydantic `ClothingItem` object (see `backend/src/models/clothing_item.py`) containing type, color, material, season, AI attributes, and metadata (`id`, `user_id`, `image_url`).

## Database

The project uses Supabase via `supabase-py`. The service expects a table named `clothing_items` and inserts classified items via `backend/src/services/database_service.py`.

Ensure your table schema can accept the JSON structure produced by the model (see `ClothingItem` model in `backend/src/models/clothing_item.py`).

## Notes and caveats

- The code uses `langchain` and `ChatGoogleGenerativeAI` to call a Google generative model; ensure `GOOGLE_API_KEY` is valid and the project has access to the required model.
- `backend/src/common/config.py` currently contains a literal fallback for `SUPABASE_SERVICE_KEY`. Replace this with a proper secret-management strategy before sharing or deploying the code.
- Image handling: `common.utils.image_to_data_uri` is used to embed images for the LLM. Ensure images exist at the provided `image_path` and are readable by the service.

## Next steps / development ideas

- Add authentication and proper extraction of `user_id` from auth tokens
- Add tests for the classification service and database insertion
- Harden secrets handling (use Vault, environment variables, or CI secrets)

## Useful files

- `backend/src/main.py` — FastAPI entrypoint
- `backend/src/services/ai_services/classify_item_service.py` — LLM integration and orchestration
- `backend/src/services/database_service.py` — Supabase persistence

---

If you want, I can also add a small example image and a minimal test harness that posts a sample request to the running server. Would you like that?
# AI-Wardrobe
AI-Warbrobe project for Gemini3 Hackaton

To test clothing item classifier execute `backend/src/test_classify_clothing.py`.
But first,

- Put your google api key in `backend/src/common/config.py`
- Put a new image name on the `backend/images` folder and change the name of the image in the `test_classify_clothing.py`