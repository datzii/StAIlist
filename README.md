# StAIlist

[![Gemini 3 Hackathon](https://img.shields.io/badge/Gemini%203-Hackathon-blue)](https://gemini3.devpost.com/?_gl=1*3ed2nw*_gcl_au*NTMxMjM1NTM1LjE3NzAzNjk2Njk.*_ga*OTg0ODg4MjIzLjE3Njc0MzI5NDc.)
[![Python](https://img.shields.io/badge/Python-3.10+-blue.svg)](https://www.python.org/)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.128.0-green.svg)](https://fastapi.tiangolo.com/)
[![Flutter](https://img.shields.io/badge/Flutter-3.10+-blue.svg)](https://flutter.dev/)
[![Supabase](https://img.shields.io/badge/Supabase-2.27.0-orange.svg)](https://supabase.com/)

A virtual wardrobe application that uses an AI-Agent powered by Google's Gemini 3 to classify clothing items from images, manage your digital closet, and generate personalized outfit recommendations. Built for the Gemini 3 Hackathon, this app allows users to upload photos of their clothes, get AI-powered categorization, create outfits, and receive daily/trip-based suggestions.

## ✨ Features

### 🤖 AI-Powered Classification
- **Automatic Clothing Recognition**: Uses Gemini 3 to analyze clothing images and extract structured attributes including:
  - Type (shirt, pants, dress, jacket, shoes, etc.)
  - Color (16 predefined colors)
  - Material (cotton, wool, leather, polyester, etc.)
  - Season (summer, winter, spring, autumn, all-season)
  - AI Attributes: style, fit, formality, pattern, confidence score

- **Image Processing**: 
  - Background removal from clothing photos
  - Digital unfolding of wrinkled garments
  - Standardization to 768x1024 canvas
  - Preservation of original colors, textures, and details

### 👤 Avatar Management
- **AI Avatar Processing**: Upload user photos with automatic background removal and straightening
- **Try-On Functionality**: Virtually try on generated outfits using AI image generation

### 👗 Outfit Generation
- **Custom Outfit Creation**: Select multiple clothing items to generate complete outfits
- **AI-Powered Try-On**: Uses Gemini 3's image generation to create realistic photos of the user wearing selected clothes
- **Outfit Classification**: Automatically categorizes outfits by occasion (casual, formal, business, etc.) and weather context (sunny, rainy, cold, etc.)

### 📅 Daily Outfit Recommendations
- **Weather-Based Suggestions**: Generates one "Outfit of the Day" based on current Barcelona weather
- **Smart Selection**: Considers temperature, weather conditions, and user's wardrobe
- **Caching System**: Stores daily recommendations to avoid regeneration
- **Mock Weather Data**: Includes seasonal weather simulation for Barcelona

### ✈️ Trip Outfit Planning
- **Multi-Day Planning**: Creates outfit recommendations for each day of a trip
- **Weather Integration**: Considers daily weather forecasts for the destination
- **Occasion-Based**: Adapts suggestions based on trip purpose (business, vacation, wedding, etc.)
- **Variety Optimization**: Ensures outfit variety across trip days while reusing appropriate items

### 📁 Wardrobe Organization
- **Digital Wardrobe**: Store and manage unlimited clothing items
- **Outfit Folders**: Organize outfits into custom folders
- **Favorites System**: Mark preferred outfits for quick access
- **CRUD Operations**: Full create, read, update, delete functionality for all items

### 📱 Cross-Platform Mobile App
- **Flutter Framework**: Native iOS, Android, and web support
- **Camera Integration**: Capture clothing photos directly in-app
- **Gallery Access**: Upload existing photos from device
- **Responsive Design**: Optimized for mobile-first experience
- **Dark Theme**: Modern UI with glass-morphism effects

## 🏗️ Architecture

```
Flutter App (Mobile/Web)
   ↓ HTTP Requests
FastAPI Backend (Cloud Run)
   ↓ AI Processing
Gemini 3 API (Image Analysis & Generation)
   ↓ Data Storage
Supabase (Postgres Database + Auth + Storage)
```

## 🛠️ Tech Stack

### Backend
- **Python 3.10+**
- **FastAPI** - Modern, fast web framework for building APIs
- **LangChain + Google Generative AI** - For AI-powered clothing classification and outfit generation
- **Supabase** - Backend-as-a-Service for database, authentication, and file storage
- **Uvicorn** - ASGI server for FastAPI
- **Pillow** - Image processing and manipulation
- **Cryptography** - Security utilities

### Frontend
- **Flutter** - Cross-platform UI framework
- **Dart 3.10+** - Programming language
- **HTTP** - API communication
- **Shared Preferences** - Local data storage
- **Camera** - Camera access for photo capture
- **Image Picker** - Gallery image selection
- **Cached Network Image** - Image caching
- **Path Provider** - File system access

### AI Models & Services
- **Gemini 3 (gemini-3-pro-preview)** - Primary AI model for image analysis, classification and recommendation
- **Gemini 3 (gemini-3-pro-image-preview)** - Primary AI model for image generation

## 📊 Data Models

### Clothing Item
```python
{
  "id": "UUID",
  "user_id": "UUID", 
  "type": "shirt|t-shirt|pants|jeans|jacket|coat|dress|skirt|shorts|hoodie|sweater|shoes|boots|sandals|accessory|hat|scarf|gloves|socks|belt|bag",
  "color": "white|black|gray|red|blue|green|yellow|orange|purple|pink|brown|beige|navy|olive|maroon|teal",
  "material": "cotton|wool|polyester|leather|denim|silk|linen|nylon|rayon|spandex|fleece|velvet",
  "season": "summer|winter|spring|autumn|all_season",
  "ai_attributes": {
    "style": "casual|formal|sporty|bohemian|minimalist",
    "fit": "slim|regular|oversized|loose",
    "formality": "low|medium|high",
    "pattern": "solid|striped|polka_dot|floral",
    "confidence_score": 0.95
  },
  "image_url": "supabase_storage_path"
}
```

### Outfit
```python
{
  "id": "UUID",
  "user_id": "UUID",
  "title": "Casual Friday Look",
  "occasion": "casual|formal|business|party|workout|beach|sleepwear|travel|date|wedding",
  "weather_context": "sunny|rainy|snowy|windy|cloudy|hot|cold|mild",
  "image_url": "generated_outfit_image_path",
  "folder_id": "UUID|null",
  "is_favorite": false,
  "clothing_items": ["item_id_1", "item_id_2", "item_id_3"],
  "created_at": "2024-01-01T00:00:00Z"
}
```

### Daily Outfit Recommendation
```python
{
  "status": "completed|computing|failed",
  "recommendations": [{
    "title": "Sunny Day Vibes",
    "description": "Perfect for warm weather with light breeze",
    "items": [{
      "id": "UUID",
      "type": "t-shirt",
      "color": "blue",
      "image_url": "signed_url",
      "selection_reason": "Light and breathable for warm weather"
    }]
  }],
  "weather": {
    "city": "Barcelona",
    "temp": 22,
    "condition": "sunny",
    "description": "Clear skies, pleasant spring day"
  }
}
```

## 🚀 Quick Start

### Prerequisites

- Python 3.10 or higher
- Flutter SDK (3.10+)
- Google Cloud account with Gemini API access
- Supabase project

### Backend Setup

1. **Navigate to backend directory**
   ```bash
   cd backend/src
   ```

2. **Install dependencies**
   ```bash
   pip install -r requirements.txt
   ```

3. **Set up environment variables**
   
   Create a `.env` file in `backend/src/` with:
   ```env
   GOOGLE_API_KEY=your-google-api-key
   SUPABASE_URL=https://your-project.supabase.co
   SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
   ```

4. **Run the backend**
   ```bash
   uvicorn main:app --host 0.0.0.0 --port 8000 --reload
   ```
   
   Or directly:
   ```bash
   python main.py
   ```

   The API will be available at `http://localhost:8000`

### Frontend Setup

1. **Navigate to frontend directory**
   ```bash
   cd frontend
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure API endpoint**
   
   Update the API base URL in `lib/config/config.dart`:
   ```dart
   const baseUrl = 'http://localhost:8000'; // or your deployed backend URL
   ```

4. **Run the app**
   ```bash
   flutter run
   ```

   For web:
   ```bash
   flutter run -d web
   ```

## 📖 API Documentation

The backend provides a comprehensive REST API. Key endpoints include:

### Authentication
- **POST** `/auth/login` - User login
- **POST** `/auth/register` - User registration

### Clothing Management
- **POST** `/clothes/add` - Upload and classify clothing item (multipart/form-data)
- **GET** `/clothes/all/{user_id}` - Get all user's clothing items
- **PUT** `/clothes/update/{user_id}/{item_id}` - Update clothing item metadata
- **DELETE** `/clothes/delete/{user_id}/{item_id}` - Delete clothing item

### Avatar Management
- **POST** `/avatars/add` - Upload and process avatar (multipart/form-data)
- **GET** `/avatars/get/{user_id}` - Get user's avatar URL

### Outfit Management
- **POST** `/outfit/generate` - Create custom outfit with AI try-on
- **GET** `/outfit/all/{user_id}` - Get all user's outfits
- **PUT** `/outfit/update/{user_id}/{outfit_id}` - Update outfit metadata
- **DELETE** `/outfit/delete/{user_id}/{outfit_id}` - Delete outfit

### Outfit Folders
- **GET** `/outfit/folders/{user_id}` - Get all folders
- **POST** `/outfit/folders/create` - Create new folder
- **PUT** `/outfit/folders/update/{user_id}/{folder_id}` - Update folder
- **DELETE** `/outfit/folders/delete/{user_id}/{folder_id}` - Delete folder

### AI-Powered Features
- **POST** `/outfit/daily/generate/{user_id}` - Generate daily outfit recommendations
- **POST** `/outfit/recommend` - Recommend outfits for specific occasions
- **POST** `/outfit/trip` - Generate trip outfit plans with weather data

For detailed API documentation, run the backend and visit `http://localhost:8000/docs` for the interactive Swagger UI.

## 🤖 AI Processing Logic

### Clothing Classification Pipeline
1. **Image Upload**: User uploads clothing photo via mobile app
2. **Preprocessing**: 
   - Remove background using Gemini 3
   - Unfold wrinkled garments digitally
   - Standardize to 768x1024 canvas
3. **AI Analysis**: Gemini 3 analyzes image and extracts structured attributes
4. **Storage**: Save processed image and metadata to Supabase

### Outfit Generation Pipeline
1. **Item Selection**: User selects clothing items from wardrobe
2. **Avatar Retrieval**: Get user's processed avatar image
3. **AI Try-On**: Gemini 3 generates image of avatar wearing selected clothes
4. **Classification**: AI analyzes generated outfit for occasion and weather context
5. **Storage**: Save outfit data and generated image

### Daily Recommendations Logic
1. **Weather Fetching**: Get current weather for Barcelona (mocked by season)
2. **Wardrobe Analysis**: Retrieve all user's clothing items with metadata
3. **AI Selection**: Gemini 3 selects optimal outfit considering weather, season, and available items
4. **Caching**: Store result for the day to avoid repeated generation

### Trip Planning Logic
1. **Weather Integration**: Accept weather forecast for each trip day
2. **Multi-Day Analysis**: Generate one outfit per day with variety optimization
3. **Item Reuse**: Allow same items across days when appropriate
4. **Occasion Adaptation**: Adjust formality and style based on trip purpose

## 📱 App Screens & Features

### Welcome Screen
- App introduction and branding
- Navigation to authentication

### Wardrobe Dashboard
- Grid view of all clothing items
- Color-coded categories (types, seasons, colors)
- Add new items via camera or gallery
- Edit/delete existing items

### Outfit Creation
- Select multiple clothing items
- AI-generated try-on preview
- Save outfits with custom titles
- Organize into folders

### Daily Recommendations
- Weather display for Barcelona
- Single outfit suggestion with reasoning
- Quick save to favorites

### Trip Planner
- Destination and occasion input
- Weather forecast integration
- Multi-day outfit suggestions
- Packing recommendations

### Profile & Settings
- Avatar upload and management
- Account settings
- App preferences

## 🗂️ Project Structure

```
StAIlist/
├── backend/
│   └── src/
│       ├── main.py                 # FastAPI application entrypoint
│       ├── requirements.txt        # Python dependencies
│       ├── .env                    # Environment variables (create this)
│       ├── common/
│       │   ├── config.py          # Configuration management
│       │   └── utils.py           # Utility functions
│       ├── models/
│       │   ├── api.py             # API request/response models
│       │   ├── clothing_item.py   # Clothing item data model
│       │   └── outfit.py          # Outfit data model
│       └── services/
│           ├── auth_service.py     # Authentication service
│           ├── database_service.py # Supabase database integration
│           ├── get_*.py            # Data retrieval services
│           └── ai_services/        # AI-powered services
│               ├── add_clothes_service.py     # Clothing classification
│               ├── add_avatar_service.py      # Avatar processing
│               ├── generate_outfit_service.py # Outfit creation
│               ├── recommend_outfit_service.py # Occasion recommendations
│               ├── daily_outfit_service.py    # Daily suggestions
│               └── trip_outfit_service.py     # Trip planning
├── frontend/
│   ├── lib/
│   │   ├── main.dart              # Flutter app entrypoint
│   │   ├── config/
│   │   │   └── config.dart        # App configuration & colors
│   │   ├── screens/               # UI screens
│   │   │   ├── welcome/           # Welcome/auth screens
│   │   │   ├── dashboard_wardrobe/# Wardrobe management
│   │   │   ├── outfit_recommend/  # Outfit features
│   │   │   ├── try_on/            # Try-on functionality
│   │   │   └── only_mobile/       # Mobile-specific screens
│   │   ├── services/              # API services
│   │   │   ├── auth_api.dart      # Authentication
│   │   │   ├── wardrobe_api.dart  # Wardrobe operations
│   │   │   ├── local_storage_*.dart # Local data management
│   │   │   └── weather_service.dart # Weather integration
│   │   └── widgets/               # Reusable UI components
│   │       ├── glass_*.dart       # Glass-morphism effects
│   │       ├── wardrobe.dart      # Wardrobe components
│   │       └── dotted_line_try_on.dart # Try-on UI
│   ├── pubspec.yaml               # Flutter dependencies
│   ├── android/                   # Android-specific files
│   ├── ios/                       # iOS-specific files
│   └── web/                       # Web-specific files
├── docs/                          # Documentation
└── README.md
```

## 🚀 Deployment

### Backend Deployment
- Containerize with Docker and deploy to Google Cloud Run
- Use Supabase for database and file storage
- Configure environment variables in your deployment platform

### Frontend Deployment
- **Android/iOS**: Build and submit to app stores
- **Web**: Deploy to Vercel, Firebase Hosting, or any static hosting service
- Update API base URL to point to your deployed backend

For detailed deployment instructions, see [docs/deployment steps.md](docs/deployment%20steps.md) and [docs/final_architecture_deplyments.md](docs/final_architecture_deplyments.md).

## 🔒 Security Notes

- Never commit API keys or service keys to version control
- Use environment variables for all sensitive configuration
- The `backend/src/common/config.py` file contains fallback defaults for development - replace with proper secrets management for production
- Implement proper authentication token validation in production

## 🤖 AI Model Configuration

The app uses two Gemini 3 model configurations:

```python
IMAGE_GENERATOR_LLM = "gemini-1.5-flash"  # For image generation and processing
REASONING_LLM = "gemini-1.5-flash"         # For structured data extraction
```

Model selection is configured in `backend/src/common/config.py`.

## 📊 Database Schema

### Core Tables (Supabase)
- `clothing_items` - User clothing inventory
- `outfits` - Generated outfit combinations
- `outfit_folders` - User-created organization folders
- `daily_outfits` - Cached daily recommendations
- `user_profiles` - Extended user information

### Storage Buckets
- `clothes/` - Processed clothing images
- `outfits/` - Generated outfit images
- `avatars/` - Processed user avatars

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
- Thanks to the FastAPI, Flutter, and Supabase communities
- Image processing powered by Pillow and AI services

## 📞 Support

If you encounter any issues or have questions, please open an issue on GitHub or contact the development team.