Logistics Supply App

A mobile application developed with Flutter for logistics management, designed to streamline the process of requesting and tracking bulk material shipments. This project was developed as a college assignment, demonstrating skills in app development, cloud functions, and API integration.

Features
User Authentication: Secure login and registration flows using Firebase Authentication.

Shipment Creation: A user-friendly interface for creating new shipment requests.

Multi-Segment Routing: The app supports complex, multi-modal logistics routes, allowing users to define a journey with a series of connected segments, each with its own mode of transport.

Simulated Route Calculation: For non-road modes (Flight, Train, Seaway) or when a Google Maps API key is unavailable, the backend calculates a simulated route with estimated distance and duration.

Real-time Route Visualization: The app displays shipment routes on an interactive Google Map, showing the entire journey as a single, connected polyline.

Past Shipments: Users can view a history of all their past and pending shipments.

Filtering and Search: Filter shipments by date range, search by origin, destination, or ID, and filter by mode of transport.

Prerequisites
To run this project locally, you will need the following:

Flutter SDK: Flutter Installation Guide

Firebase CLI: Firebase CLI Installation Guide

A Firebase Project: Set up a new project on the Firebase Console.

Google Cloud APIs: Enable the following APIs in your Google Cloud Console:

Google Maps Geocoding API

Google Maps Routes API

API Keys: You will need a Google Geocoding API Key and a Google Routes API Key.

.env file: A .env file in your project's root directory to store your API keys.

Installation
Clone the repository:

git clone [your-repo-url]
cd logistics-supply-app

Install Flutter dependencies:

flutter pub get

Set up Firebase:

Connect your Flutter app to your Firebase project using the Firebase CLI.

Enable Firebase Authentication and Firestore.

Configure API keys:

Create a .env file in the root of your project.

Add your Google API keys to the file:

GOOGLE_GEOCODING_API_KEY=your_geocoding_api_key
GOOGLE_ROUTES_API_KEY=your_routes_api_key

Deploy the Cloud Function:

Navigate to your functions directory.

Set the environment variables for your Cloud Function.

  firebase functions:config:set GOOGLE_GEOCODING_API_KEY="your_geocoding_api_key" GOOGLE_ROUTES_API_KEY="your_routes_api_key"
  firebase deploy --only functions

Run the app:

flutter run
