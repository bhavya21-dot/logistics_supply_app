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
import 'package:logistics_supply_app/screens/profile_screen.dart';
import 'package:logistics_supply_app/services/theme_provider.dart';
import 'package:logistics_supply_app/services/user_profile_service.dart';
import 'package:logistics_supply_app/models/user_profile.dart';
import 'package:provider/provider.dart';
import 'dart:async';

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
  final UserProfileService _userProfileService = UserProfileService();
  int _selectedIndex = 0;

  // Modern color scheme with cold palette
  static const Color primaryDark = Color(0xFF37474F);
  static const Color secondaryDark = Color(0xFF546E7A);
  static const Color lightGray = Color(0xFFF5F5F5);
  static const Color darkGray = Color(0xFF2C2C2C);
  static const Color mediumGray = Color(0xFF6B6B6B);
  static const Color successGreen = Color(0xFF4CAF50);
  static const Color infoBlue = Color(0xFF2196F3);

  @override
  void initState() {
    super.initState();
    final options = DefaultFirebaseOptions.currentPlatform;
    _dataService = DataService(appId: options.appId);
    
    // Start listening for shipment status changes to create notifications
    final userId = _authService.getCurrentUserId();
    if (userId != null) {
      _notificationListener.startListening(userId, options.appId);
      
      // Clear old notifications (older than 30 days)
      _clearOldNotifications(userId);
    }
  }

  // Clear old notifications to prevent clutter
  Future<void> _clearOldNotifications(String userId) async {
    try {
      // Run this in the background without blocking the UI
      _notificationService.deleteOldNotifications(userId, daysOld: 30).catchError((e) {
        print('ModernDashboard: Error deleting old notifications: $e');
      });
    } catch (e) {
      print('ModernDashboard: Error clearing old notifications: $e');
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
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;
    
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primaryDark, secondaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: primaryDark.withOpacity(0.2),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Logistics',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Welcome back, $userName',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white.withOpacity(0.9),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          Row(
            children: [
              // Theme Toggle Button
              Tooltip(
                message: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
                child: Container(
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: IconButton(
                    onPressed: () {
                      themeProvider.toggleTheme();
                    },
                    icon: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (child, animation) {
                        return RotationTransition(
                          turns: animation,
                          child: child,
                        );
                      },
                      child: Icon(
                        isDark ? Icons.light_mode : Icons.dark_mode,
                        key: ValueKey<bool>(isDark),
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
              // Profile Avatar
              Tooltip(
                message: 'View Profile',
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: Colors.white,
                    child: Text(
                      userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                      style: const TextStyle(
                        color: primaryDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats(String userId, bool isDarkMode) {
    final bgColor = isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;
    final bgGradientEnd = isDarkMode ? const Color(0xFF2A2A2A) : Colors.grey.shade50;
    final textColor = isDarkMode ? Colors.white : darkGray;
    
    return StreamBuilder<Map<String, int>>(
      stream: _dataService.getShipmentStatusCounts(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error, color: Colors.red),
                const SizedBox(height: 8),
                Text('Error loading stats', style: TextStyle(color: textColor)),
              ],
            ),
          );
        }
        
        final counts = snapshot.data ?? {};
        final totalShipments = counts['total'] ?? 0;
        final activeShipments = counts['booked'] ?? 0;

        return Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [bgColor, bgGradientEnd],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDarkMode ? 0.3 : 0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [primaryDark.withValues(alpha: 0.1), secondaryDark.withValues(alpha: 0.1)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.analytics_outlined, color: primaryDark, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Shipment Overview',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.inventory_2_outlined,
                      value: totalShipments.toString(),
                      label: 'Total Shipments',
                      color: primaryDark,
                      onTap: () => Navigator.pushNamed(context, '/my_shipments'),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.local_shipping_outlined,
                      value: activeShipments.toString(),
                      label: 'Active Orders',
                      color: successGreen,
                      onTap: () {
                        // Navigate to shipments screen with 'booked' filter
                        Navigator.pushNamed(context, '/my_shipments_active');
                      },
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
    VoidCallback? onTap,
  }) {
    Widget card = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.08), color.withValues(alpha: 0.03)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.2), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, color.withOpacity(0.8)],
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: mediumGray,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
    
    if (onTap != null) {
      card = GestureDetector(
        onTap: onTap,
        child: card,
      );
    }
    
    return card;
  }

  Widget _buildActionCards(String userId, bool isDarkMode) {
    final textColor = isDarkMode ? Colors.white : darkGray;
    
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
              color: textColor,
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
                  color: primaryDark,
                  onTap: () => Navigator.pushNamed(context, '/new_shipment'),
                  isDarkMode: isDarkMode,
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
                  isDarkMode: isDarkMode,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: _buildActionCard(
                  icon: Icons.analytics,
                  title: 'Analytics',
                  subtitle: 'View insights',
                  color: const Color(0xFF9C27B0),
                  onTap: () => Navigator.pushNamed(context, '/analytics'),
                  isDarkMode: isDarkMode,
                ),
              ),
              const SizedBox(width: 15),
              const Expanded(
                child: SizedBox.shrink(),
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
    required bool isDarkMode,
  }) {
    final bgColor = isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;
    final bgGradientEnd = isDarkMode ? const Color(0xFF2A2A2A) : Colors.grey.shade50;
    final textColor = isDarkMode ? Colors.white : darkGray;
    final subtitleColor = isDarkMode ? Colors.grey.shade400 : mediumGray;
    
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [bgColor, bgGradientEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: isDarkMode ? 0.2 : 0.15),
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
          border: Border.all(color: color.withValues(alpha: 0.1), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color, color.withValues(alpha: 0.8)],
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: textColor,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 13,
                color: subtitleColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentShipments(String userId, bool isDarkMode) {
    print('ModernDashboard: Building recent shipments for user: $userId');
    final textColor = isDarkMode ? Colors.white : darkGray;
    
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
                  color: textColor,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/my_shipments'),
                child: Text(
                  'View All',
                  style: TextStyle(
                    fontSize: 14,
                    color: primaryDark,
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
              print('ModernDashboard: RecentShipments snapshot state: ${snapshot.connectionState}');
              print('ModernDashboard: RecentShipments has data: ${snapshot.hasData}');
              print('ModernDashboard: RecentShipments has error: ${snapshot.hasError}');
              
              if (snapshot.connectionState == ConnectionState.waiting) {
                print('ModernDashboard: RecentShipments showing loading indicator');
                return const Center(child: CircularProgressIndicator());
              }
              
              if (snapshot.hasError) {
                print('ModernDashboard: RecentShipments error: ${snapshot.error}');
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error, color: Colors.red),
                      const SizedBox(height: 8),
                      Text('Error: ${snapshot.error}'),
                    ],
                  ),
                );
              }
              
              final shipments = snapshot.data ?? [];
              print('ModernDashboard: RecentShipments received ${shipments.length} shipments');
              final recentShipments = shipments.take(3).toList();
              
              if (recentShipments.isEmpty) {
                print('ModernDashboard: RecentShipments showing empty state');
                return _buildEmptyState(isDarkMode);
              }
              
              print('ModernDashboard: RecentShipments showing ${recentShipments.length} recent shipments');
              return Column(
                children: recentShipments.map((shipment) => 
                  _buildShipmentCard(shipment, isDarkMode)).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDarkMode) {
    final bgColor = isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDarkMode ? Colors.grey.shade400 : mediumGray;
    
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDarkMode ? 0.3 : 0.05),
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
            color: textColor.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 15),
          Text(
            'No shipments yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first shipment to get started',
            style: TextStyle(
              fontSize: 14,
              color: textColor.withValues(alpha: 0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildShipmentCard(Shipment shipment, bool isDarkMode) {
    final bgColor = isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDarkMode ? Colors.white : darkGray;
    final subtitleColor = isDarkMode ? Colors.grey.shade400 : mediumGray;
    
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
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDarkMode ? 0.3 : 0.05),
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
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${shipment.originCountryName} → ${shipment.destinationCountryName}',
                  style: TextStyle(
                    fontSize: 12,
                    color: subtitleColor,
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
        return primaryDark;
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
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final bgColor = isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;
    final shadowColor = isDarkMode ? Colors.black.withOpacity(0.5) : Colors.black.withOpacity(0.1);
    
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        boxShadow: [
          BoxShadow(
            color: shadowColor,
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
    String tooltipMessage = '';
    switch (index) {
      case 0:
        tooltipMessage = 'Home';
        break;
      case 1:
        tooltipMessage = 'View All Shipments';
        break;
      case 3:
        tooltipMessage = 'My Profile';
        break;
    }
    
    return Tooltip(
      message: tooltipMessage,
      child: GestureDetector(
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
            case 3: // Profile - navigate to profile screen
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
              break;
          }
        },
        child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? primaryDark : mediumGray,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isSelected ? primaryDark : mediumGray,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    ));
  }

  Widget _buildAlertsNavItem() {
    final userId = _authService.getCurrentUserId();
    final isSelected = _selectedIndex == 2;
    
    if (userId == null) {
      return _buildNavItem(Icons.notifications, 'Alerts', 2);
    }

    return Tooltip(
      message: 'View Notifications',
      child: GestureDetector(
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
                    color: isSelected ? primaryDark : mediumGray,
                    size: 24,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Alerts',
                    style: TextStyle(
                      fontSize: 10,
                      color: isSelected ? primaryDark : mediumGray,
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
    ),
    );
  }

  Widget _buildCenterActionButton() {
    return Tooltip(
      message: 'Create New Shipment',
      child: GestureDetector(
        onTap: () => Navigator.pushNamed(context, '/new_shipment'),
        child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: primaryDark,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: primaryDark.withOpacity(0.2),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Icon(
          Icons.add,
          color: Colors.white,
          size: 28,
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final userId = _authService.getCurrentUserId();
    final userEmail = _authService.getCurrentUser()?.email ?? 'Guest';

    if (userId == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return StreamBuilder<UserProfile?>(
      stream: _userProfileService.getUserProfileStream(userId),
      builder: (context, profileSnapshot) {
        final userProfile = profileSnapshot.data;
        final String userName = userProfile?.displayName ?? userEmail.split('@')[0].toCapitalized();
        final themeProvider = Provider.of<ThemeProvider>(context);
        final isDarkMode = themeProvider.isDarkMode;
        final scaffoldBgColor = isDarkMode ? const Color(0xFF121212) : lightGray;

        return Scaffold(
          backgroundColor: scaffoldBgColor,
          body: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(userName),
                  const SizedBox(height: 10),
                  _buildQuickStats(userId, isDarkMode),
                  const SizedBox(height: 25),
                  _buildActionCards(userId, isDarkMode),
                  const SizedBox(height: 25),
                  _buildRecentShipments(userId, isDarkMode),
                  const SizedBox(height: 100), // Space for bottom navigation
                ],
              ),
            ),
          ),
          bottomNavigationBar: _buildBottomNavigation(),
        );
      },
    );
  }
}