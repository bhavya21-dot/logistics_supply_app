// lib/services/google_maps_service.dart
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GoogleMapsService {
  // Get the appropriate Google Maps API key based on the platform
  static String getApiKey() {
    // For web, the API key is included in the index.html file
    if (kIsWeb) {
      return ''; // Empty string as key is in HTML
    }
    
    // For mobile and desktop platforms, return the key from environment
    // Load from environment variables
    final apiKey = const String.fromEnvironment('GOOGLE_MAPS_API_KEY', defaultValue: '');
    if (apiKey.isNotEmpty) {
      // Validate API key format (should start with AIza and be 39 characters)
      if (apiKey.startsWith('AIza') && apiKey.length == 39) {
        return apiKey;
      }
    }
    
    // Fallback to dotenv if available
    final dotenvKey = dotenv.env['GOOGLE_ROUTES_API_KEY'] ?? '';
    if (dotenvKey.isNotEmpty) {
      return dotenvKey;
    }
    
    return '';
  }
  
  // Check if Google Maps is supported on the current platform
  static bool isSupported() {
    return true;
  }
  
  // Get platform-specific map configuration
  static Map<String, dynamic> getMapConfiguration() {
    final config = {
      'mapType': MapType.normal,
      'zoomControlsEnabled': false, // Disable zoom controls to reduce resource usage
      'myLocationButtonEnabled': false,
      'compassEnabled': false, // Disable compass to reduce resource usage
      'rotateGesturesEnabled': false, // Disable rotate gestures to reduce resource usage
      'scrollGesturesEnabled': true,
      'tiltGesturesEnabled': false, // Disable tilt gestures to reduce resource usage
      'zoomGesturesEnabled': true,
    };
    return config;
  }
  
  // Handle platform-specific initialization
  static Future<void> initialize() async {
    // Platform-specific initialization code would go here
  }
}