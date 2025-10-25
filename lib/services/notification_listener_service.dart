// lib/services/notification_listener_service.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:logistics_supply_app/services/notification_service.dart';
import 'package:logistics_supply_app/models/shipment.dart';

class NotificationListenerService {
  final NotificationService _notificationService = NotificationService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription? _shipmentSubscription;
  final Map<String, DateTime> _processedNotifications = {};
  DateTime _lastCleanup = DateTime.now();

  // Start listening for shipment status changes
  void startListening(String userId, String appId) {
    _shipmentSubscription?.cancel();
    
    // Clean up old processed notifications if it's been more than 10 minutes
    final now = DateTime.now();
    if (now.difference(_lastCleanup).inMinutes > 10) {
      _cleanupProcessedNotifications();
      _lastCleanup = now;
    }
    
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
      
      // Check if we've recently processed this notification (within last 5 minutes)
      final lastProcessed = _processedNotifications[notificationKey];
      if (lastProcessed != null && 
          DateTime.now().difference(lastProcessed).inMinutes < 5) {
        print('NotificationListener: Recently processed $notificationKey, skipping');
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
          // Mark as processed
          _processedNotifications[notificationKey] = DateTime.now();
        }).catchError((error) {
          print('NotificationListener: Error creating notification: $error');
        });
      } else if (status == 'booked') {
        print('NotificationListener: Creating booking notification for $shipmentId');
        _notificationService.createBookingNotification(
          userId: userId,
          shipmentId: shipmentId,
          origin: originName,
          destination: destinationName,
        ).then((_) {
          print('NotificationListener: Booking notification created successfully');
          // Mark as processed
          _processedNotifications[notificationKey] = DateTime.now();
        }).catchError((error) {
          print('NotificationListener: Error creating notification: $error');
        });
      } else if (status == 'cancelled') {
        print('NotificationListener: Creating cancellation notification for $shipmentId');
        _notificationService.createCancellationNotification(
          userId: userId,
          shipmentId: shipmentId,
          origin: originName,
          destination: destinationName,
        ).then((_) {
          print('NotificationListener: Cancellation notification created successfully');
          // Mark as processed
          _processedNotifications[notificationKey] = DateTime.now();
        }).catchError((error) {
          print('NotificationListener: Error creating notification: $error');
        });
      }
    } catch (e) {
      print('Error handling shipment change: $e');
    }
  }

  // Clean up old processed notifications to prevent memory leaks
  void _cleanupProcessedNotifications() {
    final oneHourAgo = DateTime.now().subtract(const Duration(hours: 1));
    _processedNotifications.removeWhere((key, timestamp) => timestamp.isBefore(oneHourAgo));
  }

  // Stop listening
  void stopListening() {
    _shipmentSubscription?.cancel();
    _shipmentSubscription = null;
  }

  // Clear processed notifications cache
  void clearCache() {
    _processedNotifications.clear();
  }
}