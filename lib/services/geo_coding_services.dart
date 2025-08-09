// lib/services/geocoding_service.dart
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';

class GeocodingService {
  final String _googleMapsApiKey;

  GeocodingService(this._googleMapsApiKey);

  // --- existing forward geocoding ---
  Future<Map<String, double>?> getCoordinatesForAddress(String address) async {
    final uri = Uri.https(
      'maps.googleapis.com',
      '/maps/api/geocode/json',
      {'address': address, 'key': _googleMapsApiKey},
    );

    try {
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['results']?.isNotEmpty ?? false) {
          final loc = data['results'][0]['geometry']['location'];
          return {'latitude': loc['lat'], 'longitude': loc['lng']};
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // --- NEW reverse geocoding ---
  Future<String> countryFromLatLng(double lat, double lng) async {
    final uri = Uri.https(
      'maps.googleapis.com',
      '/maps/api/geocode/json',
      {'latlng': '$lat,$lng', 'key': _googleMapsApiKey, 'result_type': 'country'},
    );

    try {
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final components = data['results']?[0]?['address_components'] as List?;
        final country = components?.firstWhere(
          (c) => (c['types'] as List).contains('country'),
          orElse: () => null,
        );
        return country?['long_name'] ?? 'Unknown';
      }
      return 'Unknown';
    } catch (_) {
      return 'Unknown';
    }
  }
}