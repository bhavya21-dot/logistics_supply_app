import 'package:cloud_firestore/cloud_firestore.dart';
import 'route_segment.dart'; // Make sure to import the new class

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
  final List<RouteSegment> routeSegments; // The new field for hybrid routes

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

  // Update your fromJson method to parse the list of segments
  factory Shipment.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    var segmentsList = (data['routeSegments'] as List<dynamic>?)
        ?.map((segmentMap) => RouteSegment.fromFirestore(segmentMap as Map<String, dynamic>))
        .toList() ?? [];

    return Shipment(
      id: doc.id,
      userId: data['userId'] ?? '',
      originCountryName: data['originCountryName'] ?? 'N/A',
      origin: data['origin'] is Map ? Map<String, dynamic>.from(data['origin']) : {},
      destinationCountryName: data['destinationCountryName'] ?? 'N/A',
      destination: data['destination'] is Map ? Map<String, dynamic>.from(data['destination']) : {},
      volumeCubicMeters: (data['volumeCubicMeters'] ?? 0.0).toDouble(),
      status: data['status'] ?? 'pending',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      routeSegments: segmentsList,
    );
  }

  // Update your toJson method to include the list of segments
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
      'routeSegments': routeSegments.map((segment) => segment.toMap()).toList(),
    };
  }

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
