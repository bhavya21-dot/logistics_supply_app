// lib/models/route_segment.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:logistics_supply_app/services/geo_coding_services.dart';
import 'dart:math';

class RouteSegment {
  final String startCountryName;
  final String endCountryName;
  final String providerName;
  final String providerId;
  final String routeDescription;
  final double estimatedCost;
  final int estimatedTurns;
  final DateTime estimatedDeliveryTime;
  final String modeOfTransport;
  final Map<String, dynamic> startLocation;
  final Map<String, dynamic> endLocation;
  final double distance;
  
  // Enhanced location fields for sector-level addressing
  final String? startCity;
  final String? startSector;
  final String? endCity;
  final String? endSector;
  final String? formattedStartAddress;
  final String? formattedEndAddress;

  RouteSegment({
    required this.startCountryName,
    required this.endCountryName,
    required this.providerName,
    required this.providerId,
    required this.routeDescription,
    required this.estimatedCost,
    required this.estimatedTurns,
    required this.estimatedDeliveryTime,
    required this.modeOfTransport,
    required this.startLocation,
    required this.endLocation,
    required this.distance,
    this.startCity,
    this.startSector,
    this.endCity,
    this.endSector,
    this.formattedStartAddress,
    this.formattedEndAddress,
  });

  /* ---------- Firestore ---------- */
  factory RouteSegment.fromFirestore(Map<String, dynamic> data) {
    return RouteSegment(
      startCountryName: data['startCountryName'] ?? '',
      endCountryName: data['endCountryName'] ?? '',
      providerName: data['providerName'] ?? 'Unknown Provider',
      providerId: data['providerId'] ?? '',
      routeDescription: data['routeDescription'] ?? 'N/A',
      estimatedCost: (data['estimatedCost'] ?? 0.0).toDouble(),
      estimatedTurns: (data['estimatedTurns'] ?? 0).toInt(),
      estimatedDeliveryTime:
          (data['estimatedDeliveryTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      modeOfTransport: data['modeOfTransport'] ?? 'Unknown',
      startLocation: (data['startLocation'] is Map)
          ? Map<String, dynamic>.from(data['startLocation'])
          : {'latitude': 0.0, 'longitude': 0.0},
      endLocation: (data['endLocation'] is Map)
          ? Map<String, dynamic>.from(data['endLocation'])
          : {'latitude': 0.0, 'longitude': 0.0},
      distance: (data['distance'] ?? 0.0).toDouble(),
      // Enhanced location fields
      startCity: data['startCity']?.toString(),
      startSector: data['startSector']?.toString(),
      endCity: data['endCity']?.toString(),
      endSector: data['endSector']?.toString(),
      formattedStartAddress: data['formattedStartAddress']?.toString(),
      formattedEndAddress: data['formattedEndAddress']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'startCountryName': startCountryName,
      'endCountryName': endCountryName,
      'providerName': providerName,
      'providerId': providerId,
      'routeDescription': routeDescription,
      'estimatedCost': estimatedCost,
      'estimatedTurns': estimatedTurns,
      'estimatedDeliveryTime': Timestamp.fromDate(estimatedDeliveryTime),
      'modeOfTransport': modeOfTransport,
      'startLocation': startLocation,
      'endLocation': endLocation,
      'distance': distance,
      // Enhanced location fields
      if (startCity != null) 'startCity': startCity,
      if (startSector != null) 'startSector': startSector,
      if (endCity != null) 'endCity': endCity,
      if (endSector != null) 'endSector': endSector,
      if (formattedStartAddress != null) 'formattedStartAddress': formattedStartAddress,
      if (formattedEndAddress != null) 'formattedEndAddress': formattedEndAddress,
    };
  }

  /* ---------- Convenience factory ---------- */
  static Future<RouteSegment> fromCoords({
    required Map<String, dynamic> startLocation,
    required Map<String, dynamic> endLocation,
    required String mode,
    Future<String> Function(double, double)? geocoder,
    String providerName = 'Simulated Provider',
    String providerId = 'auto_generated',
    String? startCity,
    String? startSector,
    String? endCity,
    String? endSector,
  }) async {
    final apiKey = dotenv.env['GOOGLE_GEOCODING_API_KEY'] ?? '';
    final geo = geocoder ?? GeocodingService(apiKey).countryFromLatLng;

    final startCountry = await geo(startLocation['latitude'] as double, startLocation['longitude'] as double);
    final endCountry = await geo(endLocation['latitude'] as double, endLocation['longitude'] as double);

    final distance = _haversineM(startLocation, endLocation);
    final speed = {'Road': 22.2, 'Train': 22.2, 'Flight': 250, 'Seaway': 8.33}[mode] ?? 22.2;
    final duration = (distance / speed).round();

    return RouteSegment(
      startCountryName: startCountry,
      endCountryName: endCountry,
      providerName: providerName,
      providerId: providerId,
      routeDescription: 'straight_line_polyline',
      estimatedCost: distance * 0.001,
      estimatedTurns: 0,
      estimatedDeliveryTime: DateTime.now().add(Duration(seconds: duration)),
      modeOfTransport: mode,
      startLocation: startLocation,
      endLocation: endLocation,
      distance: distance,
      startCity: startCity,
      startSector: startSector,
      endCity: endCity,
      endSector: endSector,
    );
  }

  /* ---------- Haversine helper ---------- */
  static double _haversineM(Map<String, dynamic> a, Map<String, dynamic> b) {
    const R = 6_371_000; // metres
    final lat1 = (a['latitude'] as double) * pi / 180;
    final lat2 = (b['latitude'] as double) * pi / 180;
    final dLat = ((b['latitude'] as double) - (a['latitude'] as double)) * pi / 180;
    final dLng = ((b['longitude'] as double) - (a['longitude'] as double)) * pi / 180;

    final sinDLat = sin(dLat / 2) * sin(dLat / 2);
    final sinDLng = sin(dLng / 2) * sin(dLng / 2);

    final A = sinDLat + cos(lat1) * cos(lat2) * sinDLng;
    final C = 2 * atan2(sqrt(A), sqrt(1 - A));
    return R * C;
  }
}
