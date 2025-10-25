import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:logistics_supply_app/models/shipment.dart';

class DataService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final String appId;

  DataService({required this.appId});

  CollectionReference<Map<String, dynamic>> _getUserShipmentsCollection(String userId) {
    return _firestore.collection('artifacts').doc(appId).collection('users').doc(userId).collection('shipments');
  }

  Future<void> addShipment(Shipment shipment) async {
    try {
      await _getUserShipmentsCollection(shipment.userId).add(shipment.toMap());
    } catch (e) {
      print('Error adding shipment: $e');
      rethrow;
    }
  }

  Future<void> updateShipment(Shipment shipment) async {
    if (shipment.id == null) {
      throw Exception("Shipment ID cannot be null for update.");
    }
    try {
      await _getUserShipmentsCollection(shipment.userId).doc(shipment.id).update(shipment.toMap());
    } catch (e) {
      print('Error updating shipment: $e');
      rethrow;
    }
  }

  // Cancel a shipment
  Future<void> cancelShipment(Shipment shipment) async {
    if (shipment.id == null) {
      throw Exception("Shipment ID cannot be null for cancellation.");
    }
    try {
      await _getUserShipmentsCollection(shipment.userId).doc(shipment.id).update({
        'status': 'cancelled',
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      print('Error cancelling shipment: $e');
      rethrow;
    }
  }

  Stream<DocumentSnapshot> getShipmentStreamWithUserId(String userId, String shipmentId) {
    return _getUserShipmentsCollection(userId).doc(shipmentId).snapshots();
  }

  Stream<List<Shipment>> getUserShipments(
      String userId, {
      DateTime? startDate,
      DateTime? endDate,
      String? modeOfTransport,
      String? searchQuery,
      String? status,
      }) {
    Query<Map<String, dynamic>> query = _getUserShipmentsCollection(userId);

    if (startDate != null) {
      query = query.where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
    }
    if (endDate != null) {
      DateTime endOfDay = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59, 999);
      query = query.where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay));
    }

    query = query.orderBy('createdAt', descending: true);

    return query.snapshots().map((snapshot) {
      List<Shipment> shipments = snapshot.docs.map((doc) => Shipment.fromFirestore(doc)).toList();

      // In-memory filtering for mode of transport
      if (modeOfTransport != null && modeOfTransport != 'All') {
        shipments = shipments.where((shipment) {
          // Check if any of the segments match the selected mode of transport
          return shipment.routeSegments.any((segment) => segment.modeOfTransport == modeOfTransport);
        }).toList();
      }

      if (searchQuery != null && searchQuery.isNotEmpty) {
        final lowerCaseQuery = searchQuery.toLowerCase();
        shipments = shipments.where((shipment) {
          return shipment.originCountryName.toLowerCase().contains(lowerCaseQuery) ||
                 shipment.destinationCountryName.toLowerCase().contains(lowerCaseQuery) ||
                 (shipment.id?.toLowerCase().contains(lowerCaseQuery) ?? false);
        }).toList();
      }
      
      // In-memory filtering for status
      if (status != null && status.isNotEmpty) {
        shipments = shipments.where((shipment) => shipment.status == status).toList();
      }
      
      return shipments;
    });
  }

  Stream<Map<String, int>> getShipmentStatusCounts(String userId) {
    return _getUserShipmentsCollection(userId).snapshots().map((snapshot) {
      final Map<String, int> counts = {
        'total': 0,
        'pending_options': 0,
        'route_found': 0,
        'mock_route_used': 0,
        'simulated_route_used': 0,
        'booked': 0,
        'cancelled': 0,
      };

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final status = data['status'] as String? ?? 'unknown';
        counts['total'] = (counts['total'] ?? 0) + 1;
        if (counts.containsKey(status)) {
          counts[status] = (counts[status] ?? 0) + 1;
        } else {
          counts['unknown'] = (counts['unknown'] ?? 0) + 1;
        }
      }
      return counts;
    });
  }
}
