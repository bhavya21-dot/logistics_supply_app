// lib/services/notification_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:logistics_supply_app/models/notification.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collectionName = 'notifications';

  // Create a new notification
  Future<void> createNotification(AppNotification notification) async {
    try {
      print('NotificationService: Creating notification: ${notification.title}');
      final docRef = await _firestore.collection(_collectionName).add(notification.toMap());
      print('NotificationService: Notification created with ID: ${docRef.id}');
    } catch (e) {
      print('Error creating notification: $e');
      rethrow;
    }
  }

  // Get notifications for a user
  Stream<List<AppNotification>> getUserNotifications(String userId) {
    print('NotificationService: Setting up stream for userId: $userId');
    return _firestore
        .collection(_collectionName)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      print('NotificationService: Stream received ${snapshot.docs.length} documents');
      final notifications = snapshot.docs
          .map((doc) {
            try {
              return AppNotification.fromMap(doc.data(), doc.id);
            } catch (e) {
              print('Error parsing notification ${doc.id}: $e');
              return null;
            }
          })
          .where((notif) => notif != null)
          .cast<AppNotification>()
          .toList();
      
      // Sort in memory instead of using Firestore orderBy
      notifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      
      print('NotificationService: Parsed ${notifications.length} notifications');
      return notifications;
    });
  }

  // Get unread notification count
  Stream<int> getUnreadNotificationCount(String userId) {
    return _firestore
        .collection(_collectionName)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          // Filter unread in memory instead of using compound query
          final unreadCount = snapshot.docs.where((doc) {
            final data = doc.data();
            return data['isRead'] == false || data['isRead'] == null;
          }).length;
          print('NotificationService: Unread count for $userId: $unreadCount');
          return unreadCount;
        });
  }

  // Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      await _firestore
          .collection(_collectionName)
          .doc(notificationId)
          .update({'isRead': true});
    } catch (e) {
      print('Error marking notification as read: $e');
      rethrow;
    }
  }

  // Mark all notifications as read
  Future<void> markAllAsRead(String userId) async {
    try {
      final notifications = await _firestore
          .collection(_collectionName)
          .where('userId', isEqualTo: userId)
          .get();

      final batch = _firestore.batch();
      for (var doc in notifications.docs) {
        // Only update if currently unread
        final data = doc.data();
        if (data['isRead'] == false || data['isRead'] == null) {
          batch.update(doc.reference, {'isRead': true});
        }
      }

      await batch.commit();
      print('NotificationService: Marked all notifications as read for $userId');
    } catch (e) {
      print('Error marking all notifications as read: $e');
      rethrow;
    }
  }

  // Delete a notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _firestore.collection(_collectionName).doc(notificationId).delete();
    } catch (e) {
      print('Error deleting notification: $e');
      rethrow;
    }
  }

  // Create a booking notification
  Future<void> createBookingNotification({
    required String userId,
    required String shipmentId,
    required String origin,
    required String destination,
  }) async {
    final notification = AppNotification(
      userId: userId,
      title: '🎉 Shipment Booked Successfully',
      message: 'Your shipment from $origin to $destination has been booked.',
      type: 'booking',
      shipmentId: shipmentId,
      timestamp: DateTime.now(),
    );
    await createNotification(notification);
  }

  // Create a route found notification
  Future<void> createRouteFoundNotification({
    required String userId,
    required String shipmentId,
    required String origin,
    required String destination,
  }) async {
    final notification = AppNotification(
      userId: userId,
      title: '📍 Route Found',
      message: 'Route found for shipment from $origin to $destination.',
      type: 'route_found',
      shipmentId: shipmentId,
      timestamp: DateTime.now(),
    );
    await createNotification(notification);
  }

  // Create a cancellation notification
  Future<void> createCancellationNotification({
    required String userId,
    required String shipmentId,
    required String origin,
    required String destination,
  }) async {
    final notification = AppNotification(
      userId: userId,
      title: '❌ Shipment Cancelled',
      message: 'Your shipment from $origin to $destination has been cancelled.',
      type: 'cancelled',
      shipmentId: shipmentId,
      timestamp: DateTime.now(),
    );
    await createNotification(notification);
  }
}
