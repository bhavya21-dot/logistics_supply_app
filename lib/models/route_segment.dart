import 'package:cloud_firestore/cloud_firestore.dart';

class RouteSegment {
  final String providerName; 
  final String providerId;
  final String routeDescription; // This will hold the polyline data
  final double estimatedCost;
  final int estimatedTurns;
  final DateTime estimatedDeliveryTime;
  final String modeOfTransport;
  final Map<String, dynamic> startLocation; // Added start location
  final Map<String, dynamic> endLocation;   // Added end location
  final double distance; // The distance for this specific segment

  RouteSegment({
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
  });

  factory RouteSegment.fromFirestore(Map<String, dynamic> data) {
    return RouteSegment(
      providerName: data['providerName'] ?? 'Unknown Provider',
      providerId: data['providerId'] ?? '',
      routeDescription: data['routeDescription'] ?? 'N/A',
      estimatedCost: (data['estimatedCost'] ?? 0.0).toDouble(),
      estimatedTurns: (data['estimatedTurns'] ?? 0).toInt(),
      estimatedDeliveryTime: (data['estimatedDeliveryTime'] as Timestamp).toDate(),
      modeOfTransport: data['modeOfTransport'] ?? 'Unknown',
      startLocation: data['startLocation'] is Map ? Map<String, dynamic>.from(data['startLocation']) : {},
      endLocation: data['endLocation'] is Map ? Map<String, dynamic>.from(data['endLocation']) : {},
      distance: (data['distance'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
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
    };
  }
}
