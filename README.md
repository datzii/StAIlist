# StAIlist

[![Gemini 3 Hackathon](https://img.shields.io/badge/Gemini%203-Hackathon-blue)](https://gemini3.devpost.com/?_gl=1*3ed2nw*_gcl_au*NTMxMjM1NTM1LjE3NzAzNjk2Njk.*_ga*OTg0ODg4MjIzLjE3Njc0MzI5NDc.)
[![Python](https://img.shields.io/badge/Python-3.10+-blue.svg)](https://www.python.org/)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.128.0-green.svg)](https://fastapi.tiangolo.com/)
[![Flutter](https://img.shields.io/badge/Flutter-3.10+-blue.svg)](https://flutter.dev/)
[![Supabase](https://img.shields.io/badge/Supabase-2.27.0-orange.svg)](https://supabase.com/)

**Your AI-Powered Personal Stylist** 👔✨

StAIlist is an intelligent virtual wardrobe application that uses an AI Agent powered by Google's Gemini 3 AI that acts as your personal styling assistant. Upload photos of your clothes, and let AI classify them, create outfits, and generate personalized recommendations for daily wear and trips. Built for the Gemini 3 Hackathon.

Try it yourself at:
[https://stailist.firebaseapp.com](https://stailist.firebaseapp.com)

## ✨ Features

### 🤖 AI-Powered Styling Assistant
StAIlist uses an AI Agent powered by Gemini 3 to function as your personal stylist:

#### Automatic Clothing Recognition
- **AI Image Analysis**: Analyzes clothing photos and extracts structured attributes:
  - Type (shirt, pants, dress, jacket, shoes, etc.)
  - Color (16 predefined colors)
  - Material (cotton, wool, leather, polyester, etc.)
  - Season (summer, winter, spring, autumn, all-season)
  - AI Attributes: style, fit, formality, pattern, confidence score

#### Smart Image Processing
- Background removal and cleanup
- Digital unfolding of wrinkled garments
- Standardization to professional 768x1024 canvas
- Preservation of original colors, textures, and details

### 👤 Avatar & Virtual Try-On
- **AI Avatar Processing**: Upload your photo with automatic background removal
- **Virtual Try-On**: See yourself wearing outfits before buying or wearing them
- **Realistic Visualization**: Uses AI image generation for authentic outfit previews

### 👗 Intelligent Outfit Creation
- **Custom Outfit Generation**: Select items from your wardrobe and generate complete looks
- **AI-Powered Try-On**: Creates realistic photos of you wearing selected clothes
- **Smart Categorization**: Automatically classifies outfits by occasion and weather context
- **Occasion Types**: Casual, formal, business, party, workout, beach, travel, date, wedding, and more

### 📅 Daily Styling Assistant
- **Outfit of the Day**: Get AI-generated daily outfit recommendations
- **Weather-Aware**: Adapts suggestions based on current weather conditions
- **Smart Reasoning**: Explains why each outfit is perfect for the day
- **Intelligent Caching**: Stores recommendations to avoid repeated generation

### ✈️ Smart Trip Planner
- **Multi-Day Outfit Planning**: Get outfit recommendations for each day of your trip
- **Weather Integration**: Considers daily forecasts for your destination
- **Occasion-Aware**: Adapts styling based on trip purpose
- **Smart Packing**: Provides variety while optimizing item reuse across days

### ♻️ Circular Economy & Sustainability

#### 👕 Unused Clothes Insights (Mocked Feature)
- **Wear Frequency Analysis**: Detects garments you rarely or never wear based on outfit history
- **Second Life Suggestions**: Highlights clothes that could be sold, donated, or shared
- **Sustainability-Oriented UX**: Visual cues that help users identify unused items at a glance
- **Circular Economy Focus**: Encourages extending the life of garments instead of buying new ones

This feature helps reduce textile waste and promotes conscious fashion by turning unused clothes into value.

### 🌱 Social & Shared Wardrobe

#### 👥 Social Tab (Mocked Feature)
- **Friends’ Wardrobes**: Explore clothes shared by your friends on StAIlist
- **Virtual Try-On with Friends’ Clothes**: Try outfits from your friends using the AI avatar system
- **Borrow Instead of Buy**: Ask friends for garments that fit your needs for specific occasions

#### 🌍 Shared & Sustainable Fashion
- **Bigger Wardrobe, Fewer Purchases**: Multiply outfit options without owning more clothes
- **Community-Driven Sustainability**: Promotes sharing and reuse over constant consumption
- **Social Fashion Experience**: Turns fashion into a collaborative and sustainable activity

This feature positions StAIlist as a social sustainability platform, not just a styling app.

### 🛍️ Smart Shopping Assistant (Mocked Feature)

#### 🤖 AI-Powered Clothing Recommendations
- **Vendor-Aware Suggestions**: Recommends garments from external brands that fit your wardrobe
- **Style Consistency**: Matches your colors, formality level, fit, and personal style
- **Need-Based Buying**: Focuses on items that truly complement what you already own

#### 👗 Virtual Try-On Before Buying
- **Outfit Compatibility Check**: Try recommended items together with your existing clothes
- **AI Try-On Visualization**: See how new garments look on your avatar before purchasing
- **Smarter Decisions**: Reduces impulse buying and improves purchase confidence

#### 📦 Reduced Returns & Waste
- **Better Purchase Accuracy**: Helps avoid wrong style or fit choices
- **Lower Return Rates**: Fewer returns mean less packaging, transport, and CO₂ emissions

This feature enables more sustainable shopping while improving the online buying experience.

### 📁 Wardrobe Organization
- **Digital Closet**: Store and manage unlimited clothing items with AI-extracted metadata
- **Smart Folders**: Organize outfits into custom collections
- **Favorites System**: Quick access to your go-to outfits
- **Full Management**: Edit, delete, and update clothing items

### 📱 Cross-Platform Experience
- **Flutter App**: Native support for iOS, Android, and web
- **Camera Integration**: Snap photos of clothes directly in-app
- **Gallery Upload**: Add existing photos from your device
- **Mobile-First Design**: Optimized for on-the-go styling
- **Modern UI**: Glass-morphism design with dark theme

## 🏗️ Architecture

```
StAIlist Mobile App (Flutter)
   ↓ HTTP Requests
FastAPI Backend (Cloud Run)
   ↓ AI Agent Processing
Gemini 3 API (Image Analysis & Generation)
   ↓ Data & Storage
Supabase (PostgreSQL + Authentication + Cloud Storage)
```

## 🛠️ Tech Stack

### Backend
- **Python 3.10+**
- **FastAPI** - Modern, high-performance web framework
- **LangChain + Google Generative AI** - AI agent framework for Gemini 3 integration
- **Supabase** - Backend-as-a-Service (PostgreSQL, auth, storage)
- **Uvicorn** - ASGI server
- **Pillow** - Image processing and manipulation
- **Cryptography** - Security utilities

### Frontend
- **Flutter** - Cross-platform UI framework
- **Dart 3.10+** - Programming language
- **HTTP** - API communication
- **Shared Preferences** - Local storage
- **Camera & Image Picker** - Media capture and selection
- **Cached Network Image** - Image caching and optimization
- **Path Provider** - File system access

### AI & ML
- **Gemini 3 Models**:
  - **gemini-3-pro-preview** - Primary AI model for image analysis, classification and recommendation
   - **gemini-3-pro-image-preview** - Primary AI model for image generation
  - LangChain Agent Framework - For orchestrating multi-step AI tasks
- **Image Processing**: Background removal, unfolding, standardization

## 📊 Data Models

### Clothing Item
```python
{
  "id": "UUID",
  "user_id": "UUID", 
  "type": "shirt|t-shirt|pants|jeans|jacket|...",
  "color": "white|black|gray|red|blue|green|...",
  "material": "cotton|wool|polyester|leather|...",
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
  "occasion": "casual|formal|business|party|...",
  "weather_context": "sunny|rainy|snowy|windy|cold|hot|mild",
  "image_url": "generated_outfit_image_path",
  "folder_id": "UUID|null",
  "is_favorite": false,
  "clothing_items": ["item_id_1", "item_id_2", "item_id_3"],
  "created_at": "2024-01-01T00:00:00Z"
}
```

### Daily Recommendation
```python
{
  "status": "completed|computing|failed",
  "recommendations": [{
    "title": "Sunny Day Vibes",
    "description": "Perfect for warm weather with light breeze",
    "items": [...]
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
- Supabase project account

### Backend Setup

1. **Navigate to backend directory**
   ```bash
   cd backend/src
   ```

2. **Install dependencies**
   ```bash
   pip install -r requirements.txt
   ```

3. **Configure environment variables**
   
   Create a `.env` file in `backend/src/`:
   ```env
   GOOGLE_API_KEY=your-google-api-key
   SUPABASE_URL=https://your-project.supabase.co
   SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
   ```

4. **Start the backend server**
   ```bash
   uvicorn main:app --host 0.0.0.0 --port 8000 --reload
   ```
   
   The API will be available at `http://localhost:8000`
   - Interactive API docs: `http://localhost:8000/docs`

### Frontend Setup

1. **Navigate to frontend directory**
   ```bash
   cd frontend
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure backend URL**
   
   Update `lib/config/config.dart`:
   ```dart
   const baseUrl = 'http://localhost:8000'; // or your deployed backend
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

### Authentication
- **POST** `/auth/login` - User login
- **POST** `/auth/register` - User registration
- **POST** `/auth/google/login` - User login with Google provider
- **POST** `/auth/google/register` - User registration with Google provider

### Clothing Management
- **POST** `/clothes/add` - Upload and classify clothing (multipart/form-data)
  - Returns: Clothing item with AI-extracted attributes
- **GET** `/clothes/all/{user_id}` - Retrieve all user's clothing items
- **PUT** `/clothes/update/{user_id}/{item_id}` - Update clothing item metadata
- **DELETE** `/clothes/delete/{user_id}/{item_id}` - Remove clothing item

### Avatar Management
- **POST** `/avatars/add` - Upload and process user avatar (multipart/form-data)
- **GET** `/avatars/get/{user_id}` - Retrieve user's avatar

### Outfit Management
- **POST** `/outfit/generate` - Generate complete outfit with AI try-on preview
- **GET** `/outfit/all/{user_id}` - Get all user's outfits
- **PUT** `/outfit/update/{user_id}/{outfit_id}` - Update outfit metadata
- **DELETE** `/outfit/delete/{user_id}/{outfit_id}` - Delete outfit

### Outfit Organization
- **GET** `/outfit/folders/{user_id}` - Get all custom folders
- **POST** `/outfit/folders/create` - Create new folder
- **PUT** `/outfit/folders/update/{user_id}/{folder_id}` - Update folder
- **DELETE** `/outfit/folders/delete/{user_id}/{folder_id}` - Delete folder

### AI-Powered Styling
- **POST** `/outfit/daily/generate/{user_id}` - Generate Outfit of the Day
- **POST** `/outfit/recommend` - Get recommendations for specific occasions
- **POST** `/outfit/trip` - Plan outfits for multi-day trips

**Interactive Docs**: Run backend and visit `http://localhost:8000/docs`

## 🤖 AI Agent Architecture

### Clothing Classification Agent
Processes uploaded clothing photos through:
1. **Background Removal Agent**: Cleans image using vision model
2. **Image Standardization**: Normalizes to professional canvas
3. **Classification Agent**: Extracts structured attributes via Gemini 3
4. **Storage**: Persists data and optimized image to Supabase

### Outfit Generation Agent
Creates complete outfit visualizations:
1. **Item Selection**: User selects clothing items
2. **Avatar Retrieval**: Fetches processed user avatar
3. **Try-On Agent**: AI generates image of avatar in selected clothes
4. **Classification Agent**: Analyzes outfit for occasion and weather
5. **Persistence**: Saves outfit data and generated image

### Daily Stylist Agent
Generates daily outfit recommendations:
1. **Weather Analysis**: Fetches weather conditions
2. **Wardrobe Context**: Analyzes available clothing items
3. **Recommendation Agent**: Uses Gemini 3 to select optimal outfit
4. **Result Caching**: Stores recommendation for the day
5. **Smart Explanation**: Provides reasoning for selections

### Trip Planning Agent
Plans outfits for multi-day trips:
1. **Weather Forecast**: Integrates destination weather data
2. **Trip Context**: Considers occasion and duration
3. **Planning Agent**: Creates day-by-day outfit recommendations
4. **Variety Optimization**: Ensures variety while reusing items
5. **Packing Advice**: Provides overall trip styling guidance

## 📱 App Screens

### Welcome & Authentication
- Onboarding introduction
- User login/registration
- Authentication state management

### Wardrobe Dashboard
- Grid view of all clothing items
- Color-coded categories
- Add clothes via camera or gallery
- Edit/delete existing items
- Search and filter functionality
- See analytics of your wardrobe
- See clothes you are not wearing to give them a second live (mocked up feature)
- Clothes recommendations from other vendors (mocked up feature)

### Outfit Studio
- Multi-item selection interface
- AI-generated try-on preview
- Save with custom titles
- Organize into folders
- Mark as favorites

### Daily Assistant
- Weather display and conditions
- Outfit of the Day recommendation
- Styling rationale and tips
- One-click save to wardrobe

### Trip Planner
- Destination and occasion input
- Weather forecast visualization
- Day-by-day outfit suggestions
- Packing recommendations
- Trip summary insights

### Profile & Settings
- Avatar upload and management
- Account preferences
- App settings
- Data management

### Social Tab
- See clothes from you friends in StAIlyst (mocked up feature)
- Try on clothes from your friends

## 🗂️ Project Structure

```
StAIlist/
├── backend/
│   └── src/
│       ├── main.py                    # FastAPI entrypoint
│       ├── requirements.txt           # Python dependencies
│       ├── .env                       # Environment (create this)
│       ├── common/
│       │   ├── config.py             # App configuration
│       │   └── utils.py              # Utility functions
│       ├── models/
│       │   ├── api.py                # API request/response schemas
│       │   ├── clothing_item.py      # Clothing data model
│       │   └── outfit.py             # Outfit data model
│       └── services/
│           ├── auth_service.py        # Authentication
│           ├── database_service.py    # Supabase integration
│           ├── get_*.py               # Data retrieval
│           └── ai_services/           # AI Agent implementations
│               ├── add_clothes_service.py      # Clothing classification agent
│               ├── add_avatar_service.py       # Avatar processing agent
│               ├── generate_outfit_service.py  # Outfit generation agent
│               ├── recommend_outfit_service.py # Occasion recommendations
│               ├── daily_outfit_service.py     # Daily stylist agent
│               └── trip_outfit_service.py      # Trip planning agent
├── frontend/
│   ├── lib/
│   │   ├── main.dart                 # App entrypoint
│   │   ├── config/
│   │   │   └── config.dart          # Configuration & theme
│   │   ├── screens/                  # UI screens
│   │   │   ├── welcome/             # Onboarding
│   │   │   ├── dashboard_wardrobe/  # Wardrobe management
│   │   │   ├── outfit_recommend/    # Outfit features
│   │   │   ├── try_on/              # Try-on visualization
│   │   │   └── only_mobile/         # Mobile-specific
│   │   ├── services/                 # API services
│   │   │   ├── auth_api.dart        # Auth API calls
│   │   │   ├── wardrobe_api.dart    # Wardrobe operations
│   │   │   ├── local_storage_*.dart # Local storage
│   │   │   └── weather_service.dart # Weather integration
│   │   └── widgets/                  # Reusable components
│   │       ├── glass_*.dart         # Glass-morphism UI
│   │       ├── wardrobe.dart        # Wardrobe widgets
│   │       └── dotted_line_try_on.dart # Try-on UI
│   ├── pubspec.yaml                  # Flutter dependencies
│   ├── android/                      # Android build config
│   ├── ios/                          # iOS build config
│   └── web/                          # Web build config
├── docs/                             # Documentation
└── README.md
```

## 🚀 Deployment

### Backend Deployment
1. **Backend** is deployed on [Render](https://ai-wardrobe-4yoo.onrender.com). The service may enter a sleep mode during periods of inactivity, which can cause a cold start of 30–60 seconds when accessed again.

### Frontend Deployment
2. **Frontend** is deployed on [Firebase](https://gen-lang-client-0600885176.firebaseapp.com) as a web application for easy testing. Note that direct image uploads from the camera are only available when using the mobile version of the app.

See [docs/deployment steps.md](docs/deployment%20steps.md) for detailed instructions.

## 🔐 Security
- Secrets as environment variables
- Authentication via Supabase Authentication with email and google providers
- Supabase RLS (Row Level Security) for data privacy
- Enabled HTTPS for all API communication

## 💾 Database

### Core Tables (Supabase PostgreSQL)
- `clothing_items` - User's clothing inventory
- `outfits` - Generated outfit combinations
- `outfit_folders` - User-created collections
- `daily_outfits` - Cached daily recommendations
- `user_profiles` - User data and preferences

### Storage Buckets
- `clothes/` - Processed clothing images
- `outfits/` - Generated outfit visualizations
- `avatars/` - Processed user avatars

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/your-feature`)
3. Commit your changes (`git commit -m 'Add feature'`)
4. Push to the branch (`git push origin feature/your-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Built for the [Gemini 3 Hackathon](https://gemini3.devpost.com/?_gl=1*3ed2nw*_gcl_au*NTMxMjM1NTM1LjE3NzAzNjk2Njk.*_ga*OTg0ODg4MjIzLjE3Njc0MzI5NDc.)
- Powered by Google's Gemini 3 AI
- Built with FastAPI, Flutter, and Supabase
- Image processing with Pillow and AI agents

## 📞 Support

For issues, questions, or feedback, please open a GitHub issue or contact the development team.

---

**StAIlist: Your AI-Powered Personal Stylist** 👔✨
