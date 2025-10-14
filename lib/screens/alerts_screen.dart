// lib/screens/alerts_screen.dart
import 'package:flutter/material.dart';
import 'package:logistics_supply_app/models/notification.dart';
import 'package:logistics_supply_app/services/notification_service.dart';
import 'package:logistics_supply_app/services/auth_service.dart';
import 'package:logistics_supply_app/screens/route_selection_screen.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:timeago/timeago.dart' as timeago;

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final NotificationService _notificationService = NotificationService();
  final AuthService _authService = AuthService();
  late final DataService _dataService;

  // Modern color scheme
  static const Color primaryOrange = Color(0xFFFF6B35);
  static const Color lightGray = Color(0xFFF5F5F5);
  static const Color darkGray = Color(0xFF2C2C2C);
  static const Color mediumGray = Color(0xFF6B6B6B);

  @override
  void initState() {
    super.initState();
    _dataService = DataService(appId: DefaultFirebaseOptions.currentPlatform.appId);
  }

  Future<void> _handleNotificationTap(AppNotification notification) async {
    // Mark as read
    if (notification.id != null && !notification.isRead) {
      await _notificationService.markAsRead(notification.id!);
    }

    // Navigate to shipment details if shipmentId exists
    if (notification.shipmentId != null) {
      final userId = _authService.getCurrentUserId();
      if (userId != null) {
        final shipments = await _dataService.getUserShipments(userId).first;
        final shipment = shipments.firstWhere(
          (s) => s.id == notification.shipmentId,
          orElse: () => shipments.first,
        );

        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => RouteSelectionScreen(shipment: shipment),
            ),
          );
        }
      }
    }
  }

  Future<void> _markAllAsRead() async {
    final userId = _authService.getCurrentUserId();
    if (userId != null) {
      await _notificationService.markAllAsRead(userId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All notifications marked as read'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'booking':
        return const Color(0xFF4CAF50);
      case 'route_found':
        return const Color(0xFF2196F3);
      case 'cancelled':
        return const Color(0xFFF44336);
      default:
        return primaryOrange;
    }
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'booking':
        return Icons.check_circle;
      case 'route_found':
        return Icons.route;
      case 'cancelled':
        return Icons.cancel;
      default:
        return Icons.notifications;
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = _authService.getCurrentUserId();

    if (userId == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: lightGray,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: darkGray),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Alerts',
          style: TextStyle(
            color: darkGray,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          // Test notification button (for debugging)
          IconButton(
            icon: Icon(Icons.bug_report, color: darkGray),
            onPressed: () async {
              try {
                print('Creating test notification...');
                await _notificationService.createNotification(
                  AppNotification(
                    userId: userId,
                    title: '🧪 Test Notification',
                    message: 'This is a test notification to verify the system works.',
                    type: 'booking',
                    timestamp: DateTime.now(),
                  ),
                );
                print('Test notification created!');
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Test notification created!')),
                  );
                }
              } catch (e) {
                print('Error creating test notification: $e');
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
          ),
          StreamBuilder<int>(
            stream: _notificationService.getUnreadNotificationCount(userId),
            builder: (context, snapshot) {
              final unreadCount = snapshot.data ?? 0;
              if (unreadCount == 0) return const SizedBox.shrink();
              
              return TextButton(
                onPressed: _markAllAsRead,
                child: Text(
                  'Mark all read',
                  style: TextStyle(
                    color: primaryOrange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<List<AppNotification>>(
        stream: _notificationService.getUserNotifications(userId),
        builder: (context, snapshot) {
          print('AlertsScreen: StreamBuilder state: ${snapshot.connectionState}');
          print('AlertsScreen: Has data: ${snapshot.hasData}, Data count: ${snapshot.data?.length ?? 0}');
          print('AlertsScreen: Has error: ${snapshot.hasError}, Error: ${snapshot.error}');
          
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final notifications = snapshot.data ?? [];
          print('AlertsScreen: Displaying ${notifications.length} notifications');

          if (notifications.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return _buildNotificationCard(notification);
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none,
            size: 80,
            color: mediumGray.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'No notifications yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: mediumGray,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'We\'ll notify you when something happens',
            style: TextStyle(
              fontSize: 14,
              color: mediumGray.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(AppNotification notification) {
    final color = _getNotificationColor(notification.type);
    final icon = _getNotificationIcon(notification.type);

    return Dismissible(
      key: Key(notification.id ?? DateTime.now().toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (direction) {
        if (notification.id != null) {
          _notificationService.deleteNotification(notification.id!);
        }
      },
      child: GestureDetector(
        onTap: () => _handleNotificationTap(notification),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: notification.isRead 
                ? Colors.white 
                : color.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: notification.isRead 
                ? null 
                : Border.all(color: color.withOpacity(0.2), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: notification.isRead 
                                  ? FontWeight.w600 
                                  : FontWeight.w700,
                              color: darkGray,
                            ),
                          ),
                        ),
                        if (!notification.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      notification.message,
                      style: TextStyle(
                        fontSize: 13,
                        color: mediumGray,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      timeago.format(notification.timestamp),
                      style: TextStyle(
                        fontSize: 11,
                        color: mediumGray.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right,
                color: mediumGray.withOpacity(0.5),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
