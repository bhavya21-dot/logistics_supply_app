// lib/screens/modern_dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:logistics_supply_app/services/auth_service.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:logistics_supply_app/screens/login_screen.dart';
import 'package:logistics_supply_app/screens/route_selection_screen.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/utils/string_extensions.dart';
import 'package:logistics_supply_app/services/notification_service.dart';
import 'package:logistics_supply_app/services/notification_listener_service.dart';
import 'package:logistics_supply_app/screens/alerts_screen.dart';

class ModernDashboardScreen extends StatefulWidget {
  const ModernDashboardScreen({super.key});

  @override
  State<ModernDashboardScreen> createState() => _ModernDashboardScreenState();
}

class _ModernDashboardScreenState extends State<ModernDashboardScreen> {
  final AuthService _authService = AuthService();
  late final DataService _dataService;
  final NotificationService _notificationService = NotificationService();
  final NotificationListenerService _notificationListener = NotificationListenerService();
  int _selectedIndex = 0;

  // Modern color scheme
  static const Color primaryOrange = Color(0xFFFF6B35);
  static const Color lightGray = Color(0xFFF5F5F5);
  static const Color darkGray = Color(0xFF2C2C2C);
  static const Color mediumGray = Color(0xFF6B6B6B);

  @override
  void initState() {
    super.initState();
    _dataService = DataService(appId: DefaultFirebaseOptions.currentPlatform.appId);
    
    // Start listening for shipment status changes to create notifications
    final userId = _authService.getCurrentUserId();
    if (userId != null) {
      print('ModernDashboard: Starting notification listener for user: $userId');
      _notificationListener.startListening(userId, DefaultFirebaseOptions.currentPlatform.appId);
    } else {
      print('ModernDashboard: No userId found, skipping notification listener');
    }
  }

  @override
  void dispose() {
    _notificationListener.stopListening();
    super.dispose();
  }

  Future<void> _logout() async {
    await _authService.signOut();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (Route<dynamic> route) => false,
    );
  }

  Widget _buildHeader(String userName) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Logistics',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: darkGray,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Welcome back, $userName',
                style: TextStyle(
                  fontSize: 16,
                  color: mediumGray,
                ),
              ),
            ],
          ),
          CircleAvatar(
            radius: 20,
            backgroundColor: primaryOrange,
            child: Text(
              userName.isNotEmpty ? userName[0].toUpperCase() : '?',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats(String userId) {
    return StreamBuilder<Map<String, int>>(
      stream: _dataService.getShipmentStatusCounts(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final counts = snapshot.data ?? {};
        final totalShipments = counts['total'] ?? 0;
        final activeShipments = counts['booked'] ?? 0;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Shipment Overview',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: darkGray,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.local_shipping,
                      value: totalShipments.toString(),
                      label: 'Total Shipments',
                      color: primaryOrange,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.check_circle,
                      value: activeShipments.toString(),
                      label: 'Active Orders',
                      color: const Color(0xFF4CAF50),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: darkGray,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: mediumGray,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCards(String userId) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: darkGray,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: _buildActionCard(
                  icon: Icons.add,
                  title: 'New Shipment',
                  subtitle: 'Create shipment',
                  color: primaryOrange,
                  onTap: () => Navigator.pushNamed(context, '/new_shipment'),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: _buildActionCard(
                  icon: Icons.history,
                  title: 'View Orders',
                  subtitle: 'Track shipments',
                  color: const Color(0xFF2196F3),
                  onTap: () => Navigator.pushNamed(context, '/my_shipments'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 15),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: darkGray,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: mediumGray,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentShipments(String userId) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Orders',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: darkGray,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/my_shipments'),
                child: Text(
                  'View All',
                  style: TextStyle(
                    fontSize: 14,
                    color: primaryOrange,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          StreamBuilder<List<Shipment>>(
            stream: _dataService.getUserShipments(userId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              
              final shipments = snapshot.data ?? [];
              final recentShipments = shipments.take(3).toList();
              
              if (recentShipments.isEmpty) {
                return _buildEmptyState();
              }
              
              return Column(
                children: recentShipments.map((shipment) => 
                  _buildShipmentCard(shipment)).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 60,
            color: mediumGray.withOpacity(0.5),
          ),
          const SizedBox(height: 15),
          Text(
            'No shipments yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: mediumGray,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first shipment to get started',
            style: TextStyle(
              fontSize: 14,
              color: mediumGray.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildShipmentCard(Shipment shipment) {
    return GestureDetector(
      onTap: () {
        // Navigate to route selection screen if route is found
        if (shipment.status == 'route_found' || shipment.status == 'booked') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => RouteSelectionScreen(
                shipment: shipment,
              ),
            ),
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _getStatusColor(shipment.status).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _getStatusIcon(shipment.status),
              color: _getStatusColor(shipment.status),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shipment.id?.substring(0, 8) ?? 'Unknown',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: darkGray,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${shipment.originCountryName} → ${shipment.destinationCountryName}',
                  style: TextStyle(
                    fontSize: 12,
                    color: mediumGray,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getStatusColor(shipment.status).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  shipment.status.replaceAll('_', ' ').toCapitalized(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: _getStatusColor(shipment.status),
                  ),
                ),
              ),
            ],
          ),
        ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'booked':
        return const Color(0xFF4CAF50);
      case 'cancelled':
        return const Color(0xFFF44336);
      case 'route_found':
        return const Color(0xFF2196F3);
      default:
        return primaryOrange;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'booked':
        return Icons.check_circle;
      case 'cancelled':
        return Icons.cancel;
      case 'route_found':
        return Icons.route;
      default:
        return Icons.local_shipping;
    }
  }

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(Icons.home, 'Home', 0),
              _buildNavItem(Icons.search, 'Search', 1),
              _buildCenterActionButton(),
              _buildAlertsNavItem(),
              _buildNavItem(Icons.person, 'Profile', 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedIndex = index;
        });
        // Handle navigation based on index
        switch (index) {
          case 0: // Home - already on home, just scroll to top
            break;
          case 1: // Search - navigate to shipments list
            Navigator.pushNamed(context, '/my_shipments');
            break;
          case 3: // Profile - logout
            _logout();
            break;
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? primaryOrange : mediumGray,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isSelected ? primaryOrange : mediumGray,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertsNavItem() {
    final userId = _authService.getCurrentUserId();
    final isSelected = _selectedIndex == 2;
    
    if (userId == null) {
      return _buildNavItem(Icons.notifications, 'Alerts', 2);
    }

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedIndex = 2;
        });
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const AlertsScreen()),
        );
      },
      child: StreamBuilder<int>(
        stream: _notificationService.getUnreadNotificationCount(userId),
        builder: (context, snapshot) {
          final unreadCount = snapshot.data ?? 0;
          
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.notifications,
                    color: isSelected ? primaryOrange : mediumGray,
                    size: 24,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Alerts',
                    style: TextStyle(
                      fontSize: 10,
                      color: isSelected ? primaryOrange : mediumGray,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
              if (unreadCount > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF44336),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: 2,
                      ),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    child: Center(
                      child: Text(
                        unreadCount > 99 ? '99+' : unreadCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCenterActionButton() {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/new_shipment'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: primaryOrange,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: primaryOrange.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: const Icon(
          Icons.add,
          color: Colors.white,
          size: 28,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = _authService.getCurrentUserId();
    final userEmail = _authService.getCurrentUser()?.email ?? 'Guest';
    final userName = userEmail.split('@')[0].toCapitalized();

    if (userId == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: lightGray,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(userName),
              const SizedBox(height: 10),
              _buildQuickStats(userId),
              const SizedBox(height: 25),
              _buildActionCards(userId),
              const SizedBox(height: 25),
              _buildRecentShipments(userId),
              const SizedBox(height: 100), // Space for bottom navigation
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }
}