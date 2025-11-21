// lib/services/notification_listener_service.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:logistics_supply_app/services/notification_service.dart';
import 'package:logistics_supply_app/models/shipment.dart';

// Use a consistent App ID for data storage across all platforms
const String DATA_STORAGE_APP_ID = '1:111281631992:android:b6e37b732f004f7f1ec10d';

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
        .doc(DATA_STORAGE_APP_ID) // Always use the consistent App ID
        .collection('users')
        .doc(userId)
        .collection('shipments')
        .where('status', whereIn: ['route_found', 'booked', 'cancelled'])
        .snapshots()
        .listen((snapshot) {
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added || change.type == DocumentChangeType.modified) {
          _handleShipmentChange(userId, change.doc);
        }
      }
    });
  }

  // Stop listening for shipment status changes
  void stopListening() {
    _shipmentSubscription?.cancel();
    _shipmentSubscription = null;
    // Clean up processed notifications to free memory
    _processedNotifications.clear();
  }

  void _handleShipmentChange(String userId, DocumentSnapshot doc) {
    try {
      final shipment = Shipment.fromFirestore(doc);
      final shipmentId = doc.id;
      final status = shipment.status;
      
      if (status == null) return;
      
      // Generate a unique key for this notification
      final notificationKey = '$shipmentId-$status';
      
      // Check if we've already processed this notification recently
      final lastProcessed = _processedNotifications[notificationKey];
      if (lastProcessed != null && DateTime.now().difference(lastProcessed).inMinutes < 5) {
        return;
      }
      
      final originName = shipment.originCountryName;
      final destinationName = shipment.destinationCountryName;
      
      if (status == 'route_found') {
        _notificationService.createRouteFoundNotification(
          userId: userId,
          shipmentId: shipmentId,
          origin: originName,
          destination: destinationName,
        ).then((_) {
          // Mark as processed
          _processedNotifications[notificationKey] = DateTime.now();
        }).catchError((error) {
          // Handle error silently
        });
      } else if (status == 'booked') {
        _notificationService.createBookingNotification(
          userId: userId,
          shipmentId: shipmentId,
          origin: originName,
          destination: destinationName,
        ).then((_) {
          // Mark as processed
          _processedNotifications[notificationKey] = DateTime.now();
        }).catchError((error) {
          // Handle error silently
        });
      } else if (status == 'cancelled') {
        _notificationService.createCancellationNotification(
          userId: userId,
          shipmentId: shipmentId,
          origin: originName,
          destination: destinationName,
        ).then((_) {
          // Mark as processed
          _processedNotifications[notificationKey] = DateTime.now();
        }).catchError((error) {
          // Handle error silently
        });
      }
    } catch (e) {
      // Handle error silently
    }
  }

  // Clean up old processed notifications to prevent memory leaks
  void _cleanupProcessedNotifications() {
    final oneHourAgo = DateTime.now().subtract(const Duration(hours: 1));
    _processedNotifications.removeWhere((key, timestamp) => timestamp.isBefore(oneHourAgo));
  }
}