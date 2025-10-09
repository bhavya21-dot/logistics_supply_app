import 'package:flutter/material.dart';
// removed unused firebase_auth import
import 'package:logistics_supply_app/services/auth_service.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:logistics_supply_app/screens/login_screen.dart';
import 'package:logistics_supply_app/screens/route_selection_screen.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/utils/string_extensions.dart';
import 'package:logistics_supply_app/utils/currency_formatter.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService _authService = AuthService();
  late final DataService _dataService;
  // removed unused _currentUser

  // Status colors with minimalistic cold tones
  static const Map<String, Color> _statusColors = {
    'total': Color(0xFF37474F),        // Cool dark grey
    'pending_options': Color(0xFF546E7A), // Muted blue-grey
    'route_found': Color(0xFF455A64),   // Cool steel blue
    'mock_route_used': Color(0xFF607D8B), // Cool blue-grey
    'simulated_route_used': Color(0xFF5D4037), // Cool brown
    'booked': Color(0xFF388E3C),       // Muted green
    'cancelled': Color(0xFF78909C),    // Cool grey
  };

  // Professional icons for bulk operations
  static const Map<String, IconData> _statusIcons = {
    'total': Icons.inventory_2_outlined,
    'pending_options': Icons.pending_actions,
    'route_found': Icons.route,
    'mock_route_used': Icons.science_outlined,
    'simulated_route_used': Icons.timeline,
    'booked': Icons.check_circle_outline,
    'cancelled': Icons.cancel_outlined,
  };

  // Professional transport icons for bulk logistics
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
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA), // Clean light background
      appBar: AppBar(
        title: const Text('Bulk Logistics Dashboard'),
        centerTitle: false,
        actions: [
          // Professional logout button
          TextButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout, size: 18, color: Colors.white),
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

            // Minimalistic Status Grid
            StreamBuilder<Map<String, int>>(
              stream: _dataService.getShipmentStatusCounts(userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF37474F)),
                  ));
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
                  key: const ValueKey('status_grid'),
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
                      key: ValueKey('status_card_$statusKey'),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFECEFF1)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: cardColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              cardIcon, 
                              size: 24, 
                              color: Colors.white,
                              shadows: const [
                                Shadow(
                                  offset: Offset(1.0, 1.0),
                                  blurRadius: 2.0,
                                  color: Colors.black26,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  count.toString(),
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: cardColor,
                                  ),
                                ),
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

            // Recent Shipments Section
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
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            StreamBuilder<List<Shipment>>(
              stream: _dataService.getUserShipments(userId, endDate: DateTime.now()),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Text('Error loading recent shipments: ${snapshot.error}', style: const TextStyle(color: Colors.red));
                }

                final recentShipments = snapshot.data?.take(3).toList() ?? [];

                if (recentShipments.isEmpty) {
                  return Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    child: const Padding(
                      padding: EdgeInsets.all(20.0),
                      child: Center(
                        child: Text('No recent shipments to display.'),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  key: const ValueKey('recent_shipments_list'),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: recentShipments.length,
                  itemBuilder: (context, index) {
                    final shipment = recentShipments[index];
                    final statusColor = _statusColors[shipment.status] ?? Colors.grey;
                    final statusIcon = _statusIcons[shipment.status] ?? Icons.info;
                      
                    // Safely get the mode of transport from the first segment.
                    // If the list is empty, it will default to 'Unknown'.
                    final String modeOfTransport = shipment.routeSegments.isNotEmpty
                        ? shipment.routeSegments.first.modeOfTransport
                        : 'Unknown';
                    final modeIcon = _transportModeIcons[modeOfTransport] ?? Icons.help_outline;

                    return Card(
                      // CRITICAL: Add stable key for each list item
                      key: ValueKey('recent_shipment_${shipment.id}'),
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 6,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      color: Colors.white,
                      child: InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => RouteSelectionScreen(shipment: shipment),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Header row with responsive layout
                                  constraints.maxWidth < 400 ? 
                                  // Vertical layout for narrow screens
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'ID: ${shipment.id?.substring(0, 6)}...',
                                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.black87),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.grey.shade200,
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              shipment.shipmentScope,
                                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.black87),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: statusColor.withOpacity(0.15),
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  statusIcon, 
                                                  size: 16, 
                                                  color: statusColor,
                                                  shadows: const [
                                                    Shadow(
                                                      offset: Offset(0.5, 0.5),
                                                      blurRadius: 1.0,
                                                      color: Colors.black26,
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(width: 4),
                                                Flexible(
                                                  child: Text(
                                                    shipment.status.replaceAll('_', ' ').toCapitalized(),
                                                    style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w600),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ) :
                                  // Horizontal layout for wider screens
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        flex: 2,
                                        child: Text(
                                          'ID: ${shipment.id?.substring(0, 6)}...',
                                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.black87),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        flex: 3,
                                        child: Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          alignment: WrapAlignment.end,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: Colors.grey.shade200,
                                                borderRadius: BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                shipment.shipmentScope,
                                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: statusColor.withOpacity(0.15),
                                                borderRadius: BorderRadius.circular(20),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    statusIcon, 
                                                    size: 18, 
                                                    color: statusColor,
                                                    shadows: const [
                                                      Shadow(
                                                        offset: Offset(0.5, 0.5),
                                                        blurRadius: 1.0,
                                                        color: Colors.black26,
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Flexible(
                                                    child: Text(
                                                      shipment.status.replaceAll('_', ' ').toCapitalized(),
                                                      style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.w600),
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 20, thickness: 1, color: Colors.black12),
                                  // Location row with better text wrapping
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.location_on, 
                                        size: 22, 
                                        color: Theme.of(context).primaryColor,
                                        shadows: const [
                                          Shadow(
                                            offset: Offset(1.0, 1.0),
                                            blurRadius: 2.0,
                                            color: Colors.black26,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'From: ${shipment.originCountryName}',
                                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black87, fontWeight: FontWeight.w500),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'To: ${shipment.destinationCountryName}',
                                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black87, fontWeight: FontWeight.w500),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  // Mode and date row with responsive layout
                                  constraints.maxWidth < 400 ?
                                  // Vertical layout for narrow screens
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            modeIcon, 
                                            size: 20, 
                                            color: Theme.of(context).primaryColor,
                                            shadows: const [
                                              Shadow(
                                                offset: Offset(1.0, 1.0),
                                                blurRadius: 2.0,
                                                color: Colors.black26,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              'Mode: $modeOfTransport',
                                              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black87),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.calendar_today, 
                                            size: 20, 
                                            color: Theme.of(context).primaryColor,
                                            shadows: const [
                                              Shadow(
                                                offset: Offset(1.0, 1.0),
                                                blurRadius: 2.0,
                                                color: Colors.black26,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              shipment.createdAt.toLocal().toIso8601String().split('T')[0],
                                              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black87),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ) :
                                  // Horizontal layout for wider screens
                                  Row(
                                    children: [
                                      Icon(
                                        modeIcon, 
                                        size: 22, 
                                        color: Theme.of(context).primaryColor,
                                        shadows: const [
                                          Shadow(
                                            offset: Offset(1.0, 1.0),
                                            blurRadius: 2.0,
                                            color: Colors.black26,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Mode: $modeOfTransport',
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black87),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Icon(Icons.calendar_today, size: 20, color: Theme.of(context).primaryColor),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          shipment.createdAt.toLocal().toIso8601String().split('T')[0],
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black87),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 30),

            // Professional Quick Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Quick Actions',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 16),
          
            // Updated Quick Actions section with minimalistic design
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 450) {
                  // Stack buttons vertically on narrow screens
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
                          label: const Text('View Orders'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: const BorderSide(color: Color(0xFF37474F)),
                          ),
                        ),
                      ),
                    ],
                  );
                } else {
                  // Use horizontal layout on wider screens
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
                          label: const Text('View Orders'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: const BorderSide(color: Color(0xFF37474F)),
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