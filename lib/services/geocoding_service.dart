// lib/services/geo_coding_services.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class GeoCodingService {
  final String apiKey;
  GeoCodingService(this.apiKey);

  // Forward geocoding
  Future<Map<String, dynamic>?> getCoordinatesForAddress(String address) async {
    final url =
        'https://maps.googleapis.com/maps/api/geocode/json?address=${Uri.encodeComponent(address)}&key=$apiKey';
    final resp = await http.get(Uri.parse(url));
    if (resp.statusCode != 200) return null;
    final data = jsonDecode(resp.body);
    if (data['status'] != 'OK') return null;
    final loc = data['results'][0]['geometry']['location'];
    return {'latitude': loc['lat'], 'longitude': loc['lng']};
  }

  // Reverse geocoding
  Future<String> countryFromLatLng(double lat, double lng) async {
    final url =
        'https://maps.googleapis.com/maps/api/geocode/json?latlng=$lat,$lng&key=$apiKey';
    final resp = await http.get(Uri.parse(url));
    if (resp.statusCode != 200) return 'Unknown';

    final data = jsonDecode(resp.body);
    final comps = data['results']?[0]?['address_components'] as List?;
    final country = comps?.firstWhere(
      (c) => (c['types'] as List).contains('country'),
      orElse: () => null,
    );
    return country?['long_name'] ?? 'Unknown';
  }
}