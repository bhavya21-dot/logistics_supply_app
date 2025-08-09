// lib/models/shipment.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:logistics_supply_app/models/route_segment.dart';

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
  final List<RouteSegment> routeSegments;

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
    required this.routeSegments,
  });

  /* ---------- Firestore ---------- */
  factory Shipment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    final rawSegments = data['routeSegments'] as List<dynamic>? ?? [];
    final segments = rawSegments
        .map((e) => RouteSegment.fromFirestore(e as Map<String, dynamic>))
        .toList();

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
      routeSegments: segments,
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
      'routeSegments': routeSegments.map((e) => e.toMap()).toList(),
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
    List<RouteSegment>? routeSegments,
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
      routeSegments: routeSegments ?? this.routeSegments,
    );
  }
}
