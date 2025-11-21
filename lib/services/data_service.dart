import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:logistics_supply_app/models/shipment.dart';

// Use a consistent App ID for data storage across all platforms
const String DATA_STORAGE_APP_ID = '1:111281631992:android:b6e37b732f004f7f1ec10d';

class DataService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final String appId;

  DataService({required this.appId});

  CollectionReference<Map<String, dynamic>> _getUserShipmentsCollection(String userId) {
    // Always use the consistent App ID for data storage
    return _firestore.collection('artifacts').doc(DATA_STORAGE_APP_ID).collection('users').doc(userId).collection('shipments');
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
    Query<Map<String, dynamic>> query = _getUserShipmentsCollection(userId).orderBy('createdAt', descending: true);
    
    // Apply date filters at the query level
    if (startDate != null) {
      query = query.where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
    }
    
    if (endDate != null) {
      query = query.where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate));
    }
    
    // Limit results to prevent memory issues
    query = query.limit(100);
    
    return query.snapshots().map((snapshot) {
      List<Shipment> shipments = snapshot.docs.map((doc) {
        try {
          return Shipment.fromFirestore(doc);
        } catch (e) {
          return null;
        }
      }).where((shipment) => shipment != null).cast<Shipment>().toList();
      
      // Apply additional filters in memory only when necessary
      if (modeOfTransport != null && modeOfTransport.isNotEmpty) {
        shipments = shipments.where((shipment) {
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
      
      // Apply status filter at query level when possible
      if (status != null && status.isNotEmpty) {
        shipments = shipments.where((shipment) => shipment.status == status).toList();
      }
      
      return shipments;
    });
  }

  Stream<Map<String, int>> getShipmentStatusCounts(String userId) {
    // Limit the query to reduce memory usage
    return _getUserShipmentsCollection(userId)
        .limit(200) // Limit to recent shipments
        .snapshots()
        .map((snapshot) {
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
        try {
          final shipment = Shipment.fromFirestore(doc);
          counts['total'] = (counts['total'] ?? 0) + 1;
          
          final status = shipment.status;
          if (status != null && counts.containsKey(status)) {
            counts[status] = (counts[status] ?? 0) + 1;
          } else {
            counts['unknown'] = (counts['unknown'] ?? 0) + 1;
          }
        } catch (e) {
          // Skip invalid documents
        }
      }
      
      return counts;
    });
  }
}