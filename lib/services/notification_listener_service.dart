// lib/services/notification_listener_service.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:logistics_supply_app/services/notification_service.dart';
import 'package:logistics_supply_app/models/shipment.dart';

class NotificationListenerService {
  final NotificationService _notificationService = NotificationService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription? _shipmentSubscription;
  final Set<String> _processedShipments = {};

  // Start listening for shipment status changes
  void startListening(String userId, String appId) {
    _shipmentSubscription?.cancel();
    
    _shipmentSubscription = _firestore
        .collection('artifacts')
        .doc(appId)
        .collection('users')
        .doc(userId)
        .collection('shipments')
        .snapshots()
        .listen((snapshot) {
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.modified || 
            change.type == DocumentChangeType.added) {
          _handleShipmentChange(change.doc, userId);
        }
      }
    });
  }

  void _handleShipmentChange(DocumentSnapshot doc, String userId) {
    try {
      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) return;

      final shipmentId = doc.id;
      final status = data['status'] as String?;
      final originName = data['originCountryName'] as String? ?? 'Unknown';
      final destinationName = data['destinationCountryName'] as String? ?? 'Unknown';
      
      print('NotificationListener: Shipment $shipmentId status: $status');
      
      // Create unique identifier for this shipment + status combination
      final notificationKey = '${shipmentId}_$status';
      
      // Skip if we've already processed this notification
      if (_processedShipments.contains(notificationKey)) {
        print('NotificationListener: Already processed $notificationKey');
        return;
      }
      
      // Create notification based on status
      if (status == 'route_found') {
        print('NotificationListener: Creating route_found notification for $shipmentId');
        _notificationService.createRouteFoundNotification(
          userId: userId,
          shipmentId: shipmentId,
          origin: originName,
          destination: destinationName,
        ).then((_) {
          print('NotificationListener: Route_found notification created successfully');
        }).catchError((error) {
          print('NotificationListener: Error creating notification: $error');
        });
        _processedShipments.add(notificationKey);
      }
    } catch (e) {
      print('Error handling shipment change: $e');
    }
  }

  // Stop listening
  void stopListening() {
    _shipmentSubscription?.cancel();
    _shipmentSubscription = null;
  }

  // Clear processed shipments cache
  void clearCache() {
    _processedShipments.clear();
  }
}
