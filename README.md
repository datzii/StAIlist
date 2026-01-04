# AI-Wardrobe

[![Gemini 3 Hackathon](https://img.shields.io/badge/Gemini%203-Hackathon-blue)](https://ai.google.dev/competition/gemini3)
[![Python](https://img.shields.io/badge/Python-3.10+-blue.svg)](https://www.python.org/)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.128.0-green.svg)](https://fastapi.tiangolo.com/)
[![Supabase](https://img.shields.io/badge/Supabase-2.27.0-orange.svg)](https://supabase.com/)

An AI-powered virtual wardrobe application that uses Google's Gemini 3 to classify clothing items from images. Built for the Gemini 3 Hackathon, this app allows users to upload photos of their clothes, get AI-powered categorization, and manage their digital wardrobe.

## ✨ Features

- **AI-Powered Classification**: Uses Gemini 3 to analyze clothing images and extract details like type, color, material, and season
- **Avatar Processing**: AI-powered avatar image processing with background removal and straightening
- **Digital Wardrobe Management**: Store and organize your clothing items in a cloud database
- **RESTful API**: FastAPI backend providing clean endpoints for classification, avatar processing, and data management
- **Cloud-Native Architecture**: Deployed on Google Cloud Run with Supabase and Google Cloud Storage
- **Mobile-First Design**: Responsive web interface optimized for mobile devices

## 🏗️ Architecture

```
Vercel (UI)
   ↓
Cloud Run (FastAPI Backend)
   ↓
Gemini 3 API
   ↓
Supabase (Postgres Database)
   ↓
Google Cloud Storage (Images)
```

## 🛠️ Tech Stack

### Backend
- **Python 3.10+**
- **FastAPI** - Modern, fast web framework for building APIs
- **LangChain + Google Generative AI** - For AI-powered clothing classification
- **Supabase** - Backend-as-a-Service for database and authentication
- **Uvicorn** - ASGI server for FastAPI

### Frontend
- **Next.js** - React framework for the web interface
- **Vercel** - Platform for frontend deployment

### Infrastructure
- **Google Cloud Run** - Serverless container platform
- **Google Cloud Storage** - Object storage for images
- **Supabase** - Database and real-time subscriptions

## 🚀 Quick Start

### Prerequisites

- Python 3.10 or higher
- Google Cloud account with Gemini API access
- Supabase project

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/your-username/ai-wardrobe.git
   cd ai-wardrobe
   ```

2. **Install dependencies**
   ```bash
   pip install -r requirements.txt
   ```

3. **Set up environment variables**
   ```bash
   export GOOGLE_API_KEY="your-google-api-key"
   export SUPABASE_URL="https://your-project.supabase.co"
   export SUPABASE_SERVICE_KEY="your-service-key"
   ```

### Running the Backend

From the repository root:
```bash
cd backend/src
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

Or run directly:
```bash
python main.py
```

The API will be available at `http://localhost:8000`

## 📖 API Documentation

### Health Check
- **GET** `/`
- Returns service health status

### Classify Clothing Item
- **POST** `/add_clothing_item`
- **Body**:
  ```json
  {
    "user_id": "00000000-0000-0000-0000-000000000000",
    "image_path": "/absolute/or/relative/path/to/image.png"
  }
  ```

- **Response**: `ClothingItem` object with classification details

**Example using curl:**
```bash
curl -X POST http://127.0.0.1:8000/add_clothing_item \
  -H "Content-Type: application/json" \
  -d '{"user_id":"00000000-0000-0000-0000-000000000000","image_path":"/tmp/item.png"}'
```

### Add Avatar
- **POST** `/add_avatar`
- **Body**:
  ```json
  {
    "user_id": "00000000-0000-0000-0000-000000000000",
    "image_path": "/absolute/or/relative/path/to/avatar.png"
  }
  ```

- **Response**: Confirmation of avatar processing and upload

**Example using curl:**
```bash
curl -X POST http://127.0.0.1:8000/add_avatar \
  -H "Content-Type: application/json" \
  -d '{"user_id":"00000000-0000-0000-0000-000000000000","image_path":"/tmp/avatar.png"}'
```

## 🗂️ Project Structure

```
AI-Wardrobe/
├── backend/
│   └── src/
│       ├── main.py                 # FastAPI application
│       ├── common/
│       │   ├── config.py          # Configuration management
│       │   └── utils.py           # Utility functions
│       ├── models/
│       │   ├── api.py             # API request/response models
│       │   └── clothing_item.py   # Clothing item data model
│       ├── services/
│       │   ├── database_service.py # Supabase integration
│       │   └── ai_services/
│       │       ├── add_clothes_service.py # AI clothing classification service
│       │       └── add_avatar_service.py  # AI avatar processing service
│       └── db/
├── docs/                          # Documentation and diagrams
├── images/                        # Project images and assets
├── requirements.txt               # Python dependencies
└── README.md
```

## 🚀 Deployment

For deployment instructions, see [docs/deployment steps.md](docs/deployment%20steps.md) and [docs/final_architecture_deplyments.md](docs/final_architecture_deplyments.md).

### Key Deployment Components:
- **Frontend**: Deployed on Vercel
- **Backend**: Containerized and deployed on Google Cloud Run
- **Database**: Supabase (PostgreSQL)
- **Storage**: Google Cloud Storage for images

## 🔒 Security Notes

- Never commit API keys or service keys to version control
- Use environment variables for all sensitive configuration
- The `backend/src/common/config.py` file contains fallback defaults for development - replace with proper secrets management for production

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Built for the [Gemini 3 Hackathon](https://ai.google.dev/competition/gemini3)
- Powered by Google's Gemini 3 AI model
- Thanks to the FastAPI and Supabase communities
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