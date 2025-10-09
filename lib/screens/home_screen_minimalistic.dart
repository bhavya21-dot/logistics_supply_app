import 'package:flutter/material.dart';
import 'package:logistics_supply_app/services/auth_service.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:logistics_supply_app/screens/login_screen.dart';
import 'package:logistics_supply_app/screens/route_selection_screen.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/utils/string_extensions.dart';
import 'package:logistics_supply_app/utils/currency_formatter.dart';

class HomeScreenMinimalistic extends StatefulWidget {
  const HomeScreenMinimalistic({super.key});

  @override
  State<HomeScreenMinimalistic> createState() => _HomeScreenMinimalisticState();
}

class _HomeScreenMinimalisticState extends State<HomeScreenMinimalistic> {
  final AuthService _authService = AuthService();
  late final DataService _dataService;

  // Minimalistic cold color palette for professional bulk ordering
  static const Map<String, Color> _statusColors = {
    'total': Color(0xFF37474F),
    'pending_options': Color(0xFF546E7A),
    'route_found': Color(0xFF455A64),
    'mock_route_used': Color(0xFF607D8B),
    'simulated_route_used': Color(0xFF5D4037),
    'booked': Color(0xFF388E3C),
    'cancelled': Color(0xFF78909C),
  };

  // Professional icons for bulk operations
  static const Map<String, IconData> _statusIcons = {
    'total': Icons.inventory_2_outlined,
    'pending_options': Icons.pending_actions_outlined,
    'route_found': Icons.route_outlined,
    'mock_route_used': Icons.science_outlined,
    'simulated_route_used': Icons.timeline_outlined,
    'booked': Icons.check_circle_outline,
    'cancelled': Icons.cancel_outlined,
  };

  static const Map<String, IconData> _transportModeIcons = {
    'Road': Icons.local_shipping_outlined,
    'Flight': Icons.flight_outlined,
    'Train': Icons.train_outlined,
    'Seaway': Icons.directions_boat_outlined,
  };

  @override
  void initState() {
    super.initState();
    _dataService = DataService(appId: DefaultFirebaseOptions.currentPlatform.appId);
  }

  Future<void> _logout() async {
    await _authService.signOut();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = _authService.getCurrentUserId();
    final userEmail = _authService.getCurrentUser()?.email ?? 'Guest';
    final userName = userEmail.split('@')[0].toCapitalized();

    if (userId == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8F9FA),
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF37474F)),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Bulk Logistics Dashboard'),
        centerTitle: false,
        actions: [
          TextButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout_outlined, size: 18, color: Colors.white),
            label: const Text('Logout', style: TextStyle(color: Colors.white)),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Professional welcome section
            Container(
              padding: const EdgeInsets.all(24.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFECEFF1)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFF37474F),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Center(
                      child: Text(
                        userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, $userName',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Manage your bulk shipments efficiently',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Shipment Overview
            Text(
              'Shipment Overview',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            StreamBuilder<Map<String, int>>(
              stream: _dataService.getShipmentStatusCounts(userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF37474F)),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFECEFF1)),
                    ),
                    child: Text(
                      'Error loading summary: ${snapshot.error}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF78909C),
                      ),
                    ),
                  );
                }

                final counts = snapshot.data ?? {};
                final List<String> displayStatuses = [
                  'total', 'pending_options', 'route_found', 'simulated_route_used', 'booked', 'cancelled'
                ];

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 2.2,
                  ),
                  itemCount: displayStatuses.length,
                  itemBuilder: (context, index) {
                    final statusKey = displayStatuses[index];
                    final count = counts[statusKey] ?? 0;
                    final String displayText = statusKey.replaceAll('_', ' ').toTitleCase();
                    final Color cardColor = _statusColors[statusKey] ?? const Color(0xFF78909C);
                    final IconData cardIcon = _statusIcons[statusKey] ?? Icons.inventory_2_outlined;

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFECEFF1)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: cardColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(cardIcon, size: 18, color: cardColor),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  count.toString(),
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: cardColor,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  displayText,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: const Color(0xFF78909C),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 32),

            // Recent Orders
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Orders',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pushNamed('/my_shipments');
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF37474F),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  child: const Text('View All Orders'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            StreamBuilder<List<Shipment>>(
              stream: _dataService.getUserShipments(userId, endDate: DateTime.now()),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF37474F)),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFECEFF1)),
                    ),
                    child: Text(
                      'Error loading recent orders: ${snapshot.error}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF78909C),
                      ),
                    ),
                  );
                }

                final recentShipments = snapshot.data?.take(3).toList() ?? [];

                if (recentShipments.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFECEFF1)),
                    ),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 48,
                            color: const Color(0xFF78909C).withOpacity(0.5),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No recent orders',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF78909C),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Column(
                  children: recentShipments.map((shipment) {
                    final statusColor = _statusColors[shipment.status] ?? const Color(0xFF78909C);
                    final statusIcon = _statusIcons[shipment.status] ?? Icons.inventory_2_outlined;
                    final String modeOfTransport = shipment.routeSegments.isNotEmpty
                        ? shipment.routeSegments.first.modeOfTransport
                        : 'Unknown';
                    final modeIcon = _transportModeIcons[modeOfTransport] ?? Icons.help_outline;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFECEFF1)),
                      ),
                      child: InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => RouteSelectionScreen(shipment: shipment),
                            ),
                          );
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Order #${shipment.id?.substring(0, 8) ?? 'Unknown'}',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: statusColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(statusIcon, size: 12, color: statusColor),
                                      const SizedBox(width: 4),
                                      Text(
                                        shipment.status.replaceAll('_', ' ').toCapitalized(),
                                        style: TextStyle(
                                          color: statusColor,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.location_on_outlined, size: 14, color: const Color(0xFF78909C)),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    '${shipment.originCountryName} → ${shipment.destinationCountryName}',
                                    style: Theme.of(context).textTheme.bodySmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(modeIcon, size: 14, color: const Color(0xFF78909C)),
                                const SizedBox(width: 4),
                                Text(
                                  modeOfTransport,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 32),

            // Quick Actions
            Text(
              'Quick Actions',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 450) {
                  return Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pushNamed('/new_shipment');
                          },
                          icon: const Icon(Icons.add_outlined, size: 18),
                          label: const Text('Create Bulk Order'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pushNamed('/my_shipments');
                          },
                          icon: const Icon(Icons.inventory_2_outlined, size: 18),
                          label: const Text('View All Orders'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: const BorderSide(color: Color(0xFF37474F), width: 1.5),
                            foregroundColor: const Color(0xFF37474F),
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                } else {
                  return Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pushNamed('/new_shipment');
                          },
                          icon: const Icon(Icons.add_outlined, size: 18),
                          label: const Text('Create Bulk Order'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pushNamed('/my_shipments');
                          },
                          icon: const Icon(Icons.inventory_2_outlined, size: 18),
                          label: const Text('View All Orders'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: const BorderSide(color: Color(0xFF37474F), width: 1.5),
                            foregroundColor: const Color(0xFF37474F),
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}