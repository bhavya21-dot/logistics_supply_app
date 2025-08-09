import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';

class GeocodingService {
  final String _googleMapsApiKey;

  GeocodingService(this._googleMapsApiKey);

  Future<Map<String, double>?> getCoordinatesForAddress(String address) async {
    final uri = Uri.https(
      'maps.googleapis.com',
      '/maps/api/geocode/json',
      {
        'address': address,
        'key': _googleMapsApiKey,
      },
    );

    try {
      print('DEBUG GeocodingService: Making HTTP request to $uri');
      final response = await http.get(uri);
      print('DEBUG GeocodingService: HTTP response status: ${response.statusCode}');
      print('DEBUG GeocodingService: HTTP response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['results'] != null && data['results'].isNotEmpty) {
          final location = data['results'][0]['geometry']['location'];
          print('DEBUG GeocodingService: Successfully geocoded $address to ${location['lat']}, ${location['lng']}');
          return {
            'latitude': location['lat'],
            'longitude': location['lng'],
          };
        } else {
          print('Geocoding API: No results for $address. Status: ${data['status']}');
          if (data['error_message'] != null) {
            print('Geocoding API Error Message: ${data['error_message']}');
          }
          return null;
        }
      } else {
        print('Geocoding API HTTP error: ${response.statusCode}, Body: ${response.body}');
        return null;
      }
    } on SocketException catch (e) {
      print('Geocoding API Network Error: ${e.message}');
      return null;
    } on FormatException catch (e) {
      print('Geocoding API JSON Format Error: ${e.message}');
      return null;
    } catch (e) {
      print('Error during geocoding API call: $e');
      if (e.toString().contains('SecurityException') || e.toString().contains('calling package name')) {
        print('POSSIBLE API KEY RESTRICTION ISSUE: Check your Google Cloud Console API key restrictions (package name, SHA-1 fingerprint).');
      }
      return null;
    }
  }
}
