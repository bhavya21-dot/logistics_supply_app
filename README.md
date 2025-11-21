# Logistics Supply App

[![Flutter](https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white)](https://flutter.dev/)
[![Firebase](https://img.shields.io/badge/Firebase-039BE5?style=for-the-badge&logo=Firebase&logoColor=white)](https://firebase.google.com/)
[![Python](https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white)](https://www.python.org/)
[![Google Maps](https://img.shields.io/badge/Google%20Maps-4285F4?style=for-the-badge&logo=google-maps&logoColor=white)](https://developers.google.com/maps)

A comprehensive cross-platform logistics management application built with Flutter for creating and tracking bulk material shipments. This project demonstrates advanced mobile development skills with real-time tracking, cloud functions, and API integrations.

<p align="center">
  <img src="https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white" />
  <img src="https://img.shields.io/badge/iOS-000000?style=for-the-badge&logo=ios&logoColor=white" />
  <img src="https://img.shields.io/badge/Windows-0078D6?style=for-the-badge&logo=windows&logoColor=white" />
  <img src="https://img.shields.io/badge/macOS-000000?style=for-the-badge&logo=macos&logoColor=white" />
  <img src="https://img.shields.io/badge/Linux-FCC624?style=for-the-badge&logo=linux&logoColor=black" />
  <img src="https://img.shields.io/badge/Web-4285F4?style=for-the-badge&logo=google-chrome&logoColor=white" />
</p>

## 📋 Table of Contents

- [Features](#features)
- [Architecture](#architecture)
- [Tech Stack](#tech-stack)
- [Screenshots](#screenshots)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Environment Setup](#environment-setup)
- [Cross-Platform Configuration](#cross-platform-configuration)
- [Deployment](#deployment)
- [Project Structure](#project-structure)
- [API Integrations](#api-integrations)
- [Cloud Functions](#cloud-functions)
- [Performance Optimizations](#performance-optimizations)
- [Contributing](#contributing)
- [License](#license)

## 🚀 Features

### 🔐 User Authentication
- Secure login and registration using Firebase Authentication
- Session management and user state persistence

### 📦 Shipment Management
- Create new shipment requests with detailed cargo information
- Multi-segment routing with various transport modes (Road, Flight, Train, Seaway)
- Volume-based pricing calculations

### 🛣️ Route Planning & Visualization
- Interactive Google Maps integration for route visualization
- Real-time route display with polylines connecting all segments
- Origin and destination markers with detailed information
- Enhanced polyline rendering with optimized point reduction for better performance

### 📊 Real-time Tracking
- Live shipment tracking with simulated vehicle movement
- Status updates and progress indicators
- Estimated time of arrival calculations

### 📚 Shipment History & Search
- Comprehensive shipment history with filtering capabilities
- Search by date range, origin, destination, or shipment ID
- Filter by transport mode and shipment status

### 🎨 User Experience
- Dark/Light theme toggle with persistent preferences
- Responsive design for all device sizes
- Minimalistic UI with cold color palette
- Intuitive navigation and user flows

### 📍 Location Intelligence
- Enhanced geocoding for Indian metropolitan areas
- Landmark integration for precise location selection
- Sector-based address formatting for major cities

## 🏗️ Architecture

```mermaid
graph TB
    A[Flutter Frontend] --> B[Firebase Authentication]
    A --> C[Firebase Firestore]
    A --> D[Google Maps APIs]
    C --> E[Cloud Functions]
    E --> F[Google Maps APIs]
    E --> G[Route Calculation Engine]
    
    subgraph "Frontend"
        A
    end
    
    subgraph "Backend Services"
        B
        C
        D
    end
    
    subgraph "Cloud Functions"
        E
        F
        G
    end
```

## 🛠️ Tech Stack

### Frontend
- **[Flutter](https://flutter.dev/)** - Cross-platform mobile development framework
- **[Dart](https://dart.dev/)** - Programming language
- **[Google Maps SDK](https://developers.google.com/maps/documentation)** - Map visualization
- **[Provider](https://pub.dev/packages/provider)** - State management

### Backend
- **[Firebase](https://firebase.google.com/)** - Authentication and database
- **[Cloud Firestore](https://firebase.google.com/products/firestore)** - NoSQL database
- **[Firebase Cloud Functions](https://firebase.google.com/products/functions)** - Serverless functions

### Cloud Functions
- **[Python 3.13](https://www.python.org/)** - Backend logic implementation
- **Google Maps Geocoding API** - Address to coordinates conversion
- **Google Maps Routes API** - Route calculation and optimization

## 📸 Screenshots

> _Screenshots will be added here to showcase the app's UI_

## 📋 Prerequisites

Before you begin, ensure you have met the following requirements:

- **Flutter SDK** (3.8.1 or higher) - [Installation Guide](https://flutter.dev/docs/get-started/install)
- **Firebase CLI** - [Installation Guide](https://firebase.google.com/docs/cli)
- **Google Cloud Account** with billing enabled
- **Git** - [Installation Guide](https://git-scm.com/book/en/v2/Getting-Started-Installing-Git)

## 🚀 Installation

1. **Clone the repository**
   ```bash
   git clone [your-repo-url]
   cd logistics-supply-app
   ```

2. **Install Flutter dependencies**
   ```bash
   flutter pub get
   ```

3. **Set up platform-specific configurations**
   ```bash
   flutter create --org com.example --project-name logistics_supply_app .
   ```

## 🔧 Environment Setup

1. **Create Firebase Project**
   - Go to [Firebase Console](https://console.firebase.google.com/)
   - Create a new project
   - Enable Authentication and Firestore

2. **Configure Firebase in App**
   - Download `google-services.json` for Android
   - Download `GoogleService-Info.plist` for iOS
   - Place files in respective platform directories

3. **Enable Google Cloud APIs**
   - Enable Google Maps Geocoding API
   - Enable Google Maps Routes API

4. **Create Environment File**
   Create a `.env` file in the project root:
   ```env
   GOOGLE_GEOCODING_API_KEY=your_geocoding_api_key_here
   GOOGLE_ROUTES_API_KEY=your_routes_api_key_here
   ```

## 🌐 Cross-Platform Configuration

### Android
1. Add Google Maps API key to `android/app/src/main/res/values/strings.xml`:
   ```xml
   <string name="google_maps_api_key">YOUR_API_KEY</string>
   ```
2. Ensure internet permissions in `AndroidManifest.xml`:
   ```xml
   <uses-permission android:name="android.permission.INTERNET" />
   ```

### iOS
1. Add Google Maps API key to `ios/Runner/Info.plist`:
   ```xml
   <key>GMSApiKey</key>
   <string>YOUR_API_KEY</string>
   ```
2. Add location permissions:
   ```xml
   <key>NSLocationWhenInUseUsageDescription</key>
   <string>This app needs location access to display maps and track shipments.</string>
   ```

### Web
1. Add Google Maps script to `web/index.html`:
   ```html
   <script src="https://maps.googleapis.com/maps/api/js?key=YOUR_API_KEY"></script>
   ```

### Desktop (Windows, macOS, Linux)
1. Google Maps Flutter supports desktop platforms with web-based rendering
2. Ensure proper internet connectivity for map loading

### Platform-Specific Considerations
- **Android**: Uses native Google Maps SDK
- **iOS**: Uses native Google Maps SDK
- **Web**: Uses Google Maps JavaScript API
- **Desktop**: Uses web-based rendering through Flutter Web support

## ☁️ Deployment

### Frontend Deployment
```bash
# Build for release
flutter build apk --release      # Android
flutter build ios --release      # iOS
flutter build web                # Web
flutter build linux              # Linux
flutter build windows            # Windows
flutter build macos              # macOS
```

### Cloud Functions Deployment
```bash
# Navigate to functions directory
cd cloud_function(Python)

# Set environment variables
firebase functions:config:set \
  GOOGLE_GEOCODING_API_KEY="your_geocoding_api_key" \
  GOOGLE_ROUTES_API_KEY="your_routes_api_key"

# Deploy functions
firebase deploy --only functions
```

## 📁 Project Structure

```
lib/
├── models/                 # Data models and entities
│   ├── notification.dart
│   ├── route_segment.dart
│   ├── shipment.dart
│   └── user_profile.dart
├── screens/                # UI screens and pages
│   ├── alerts_screen.dart
│   ├── analytics_dashboard_screen.dart
│   ├── dedicated_tracking_screen.dart
│   ├── live_tracking_screen.dart
│   ├── login_screen.dart
│   ├── modern_dashboard_screen.dart
│   ├── past_shipment_screen.dart
│   ├── profile_screen.dart
│   ├── route_selection_screen.dart
│   ├── shipment_details_screen.dart
│   ├── shipment_input_screen.dart
│   └── signup_screen.dart
├── services/               # Business logic and API services
│   ├── auth_service.dart
│   ├── data_service.dart
│   ├── geo_coding_services.dart
│   ├── google_maps_service.dart
│   ├── notification_listener_service.dart
│   ├── notification_service.dart
│   ├── theme_provider.dart
│   └── user_profile_service.dart
├── utils/                  # Utility functions and helpers
│   ├── currency_formatter.dart
│   ├── indian_metro_sectors.dart
│   └── string_extensions.dart
├── widgets/                # Reusable UI components
│   └── location_selector_widget.dart
├── firebase_options.dart
└── main.dart

cloud_function(Python)/
├── main.py                 # Cloud functions implementation
├── requirements.txt        # Python dependencies
└── firebase.json           # Firebase configuration
```

## 🔌 API Integrations

### Google Maps APIs
- **Geocoding API**: Converts addresses to geographic coordinates
- **Routes API**: Calculates optimal routes and provides distance/duration estimates

### Firebase Services
- **Authentication**: User registration, login, and session management
- **Firestore**: Real-time database for storing shipments, users, and notifications

## ⚙️ Cloud Functions

The backend logic is implemented using Firebase Cloud Functions in Python:

### Key Functions
- **Shipment Processing**: Handles new shipment creation and route calculation
- **Notification Generation**: Creates alerts for shipment status changes
- **Route Optimization**: Calculates optimal multi-segment routes

### Environment Configuration
```bash
firebase functions:config:set \
  GOOGLE_GEOCODING_API_KEY="your_api_key" \
  GOOGLE_ROUTES_API_KEY="your_api_key"
```

## ⚡ Performance Optimizations

### Memory Management
- Optimized StreamBuilder implementations to reduce unnecessary rebuilds
- Implemented proper disposal of resources in all screens and services
- Added limits to data fetching to prevent memory issues
- Enhanced garbage collection for notification services

### UI Performance
- Reduced excessive debug logging for production builds
- Optimized polyline rendering with point reduction algorithms
- Implemented throttling mechanisms for map updates
- Added proper error handling to prevent UI freezes

### Data Efficiency
- Used Firestore queries with proper indexing and filtering
- Implemented pagination for large data sets
- Applied data filtering at the query level instead of in memory
- Optimized notification service with compound queries

### Map Optimization
- Enhanced Google Maps rendering with reduced marker count
- Implemented polyline point optimization for better performance
- Added proper camera adjustment delays to prevent flickering
- Improved map widget stability with consistent keys

## 🤝 Contributing

Contributions are welcome! Here's how you can contribute:

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/AmazingFeature`
3. Commit your changes: `git commit -m 'Add some AmazingFeature'`
4. Push to the branch: `git push origin feature/AmazingFeature`
5. Open a pull request

Please ensure your code follows the existing style and includes appropriate tests.

## 📄 License

This project was developed as a college assignment and is intended for educational purposes. All rights reserved.

---

<p align="center">
  Made with ❤️ for logistics management
</p>