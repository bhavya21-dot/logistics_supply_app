// lib/services/google_maps_service.dart
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;
import 'package:google_maps_flutter/google_maps_flutter.dart';

class GoogleMapsService {
  // Get the appropriate Google Maps API key based on the platform
  static String getApiKey() {
    // For web, the API key is included in the index.html file
    if (kIsWeb) {
      return ''; // Empty string as key is in HTML
    }
    
    // For mobile platforms, return the key from environment
    // In a real implementation, you would get this from a secure source
    return const String.fromEnvironment('GOOGLE_MAPS_API_KEY', defaultValue: '');
  }
  
  // Check if Google Maps is supported on the current platform
  static bool isSupported() {
    // Google Maps is supported on all platforms
    return true;
  }
  
  // Get platform-specific map configuration
  static Map<String, dynamic> getMapConfiguration() {
    return {
      'mapType': MapType.normal,
      'zoomControlsEnabled': true,
      'myLocationButtonEnabled': false,
      'compassEnabled': true,
      'rotateGesturesEnabled': true,
      'scrollGesturesEnabled': true,
      'tiltGesturesEnabled': true,
      'zoomGesturesEnabled': true,
    };
  }
  
  // Handle platform-specific initialization
  static Future<void> initialize() async {
    // Platform-specific initialization code would go here
    // For example, requesting location permissions on mobile
  }
}