import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:logistics_supply_app/models/route_segment.dart';

// Helper class to represent the new available routes structure
class AvailableRoutes {
  final List<RouteSegment> shortestPath;
  final List<RouteSegment> safestPath;
  
  AvailableRoutes({required this.shortestPath, required this.safestPath});

  factory AvailableRoutes.fromFirestore(Map<String, dynamic> data) {
    // Handle both old nested structure and new direct structure
    List<dynamic> shortestPathData;
    List<dynamic> safestPathData;
    
    if (data['shortestPath'] is Map && data['shortestPath'].containsKey('segments')) {
      // Old nested structure: shortestPath.segments
      shortestPathData = (data['shortestPath']['segments'] as List<dynamic>? ?? []);
    } else {
      // New direct structure: shortestPath is directly a list
      shortestPathData = (data['shortestPath'] as List<dynamic>? ?? []);
    }
    
    if (data['safestPath'] is Map && data['safestPath'].containsKey('segments')) {
      // Old nested structure: safestPath.segments
      safestPathData = (data['safestPath']['segments'] as List<dynamic>? ?? []);
    } else {
      // New direct structure: safestPath is directly a list
      safestPathData = (data['safestPath'] as List<dynamic>? ?? []);
    }

    return AvailableRoutes(
      shortestPath: shortestPathData.map((e) => RouteSegment.fromFirestore(e as Map<String, dynamic>)).toList(),
      safestPath: safestPathData.map((e) => RouteSegment.fromFirestore(e as Map<String, dynamic>)).toList(),
    );
  }
}


class Shipment {
  final String? id;
  final String userId;
  final String originCountryName;
  final Map<String, dynamic> origin;
  final String destinationCountryName;
  final Map<String, dynamic> destination;
  final double volumeCubicMeters;
  final String status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final AvailableRoutes? availableRoutes; // New field for both path options
  final String? routePreference; // Retained to track user's choice
  final String shipmentScope; // 'Global' or 'India Metros'

  // This property will return the currently selected path's segments
  List<RouteSegment> get routeSegments {
    if (availableRoutes == null) return [];
    return routePreference == 'Safest Path'
        ? availableRoutes!.safestPath
        : availableRoutes!.shortestPath;
  }

  Shipment({
    this.id,
    required this.userId,
    required this.originCountryName,
    required this.origin,
    required this.destinationCountryName,
    required this.destination,
    required this.volumeCubicMeters,
    this.status = 'pending',
    required this.createdAt,
    this.updatedAt,
    this.availableRoutes,
    this.routePreference,
    this.shipmentScope = 'Global',
  });

  /* ---------- Firestore ---------- */
  factory Shipment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    final availableRoutesData = (data['availableRoutes'] is Map)
        ? AvailableRoutes.fromFirestore(data['availableRoutes'])
        : null;

    return Shipment(
      id: doc.id,
      userId: data['userId'] ?? '',
      originCountryName: data['originCountryName'] ?? 'N/A',
      origin: (data['origin'] is Map)
          ? Map<String, dynamic>.from(data['origin'])
          : {'latitude': 0.0, 'longitude': 0.0},
      destinationCountryName: data['destinationCountryName'] ?? 'N/A',
      destination: (data['destination'] is Map)
          ? Map<String, dynamic>.from(data['destination'])
          : {'latitude': 0.0, 'longitude': 0.0},
      volumeCubicMeters: (data['volumeCubicMeters'] ?? 0.0).toDouble(),
      status: data['status'] ?? 'pending',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      availableRoutes: availableRoutesData,
      routePreference: data['routePreference'] ?? 'Shortest Path',
      shipmentScope: data['shipmentScope'] ?? 'Global',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'originCountryName': originCountryName,
      'origin': origin,
      'destinationCountryName': destinationCountryName,
      'destination': destination,
      'volumeCubicMeters': volumeCubicMeters,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'routePreference': routePreference,
      'shipmentScope': shipmentScope,
      'availableRoutes': availableRoutes != null ? {
        'shortestPath': availableRoutes!.shortestPath.map((seg) => seg.toMap()).toList(),
        'safestPath': availableRoutes!.safestPath.map((seg) => seg.toMap()).toList(),
      } : null,
    };
  }

  /* ---------- copy-with ---------- */
  Shipment copyWith({
    String? id,
    String? userId,
    String? originCountryName,
    Map<String, dynamic>? origin,
    String? destinationCountryName,
    Map<String, dynamic>? destination,
    double? volumeCubicMeters,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    AvailableRoutes? availableRoutes,
    String? routePreference,
    String? shipmentScope,
  }) {
    return Shipment(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      originCountryName: originCountryName ?? this.originCountryName,
      origin: origin ?? this.origin,
      destinationCountryName: destinationCountryName ?? this.destinationCountryName,
      destination: destination ?? this.destination,
      volumeCubicMeters: volumeCubicMeters ?? this.volumeCubicMeters,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      availableRoutes: availableRoutes ?? this.availableRoutes,
      routePreference: routePreference ?? this.routePreference,
      shipmentScope: shipmentScope ?? this.shipmentScope,
    );
  }
}
