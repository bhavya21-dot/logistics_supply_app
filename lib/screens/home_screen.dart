import 'package:flutter/material.dart';
// removed unused firebase_auth import
import 'package:logistics_supply_app/services/auth_service.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:logistics_supply_app/screens/login_screen.dart';
import 'package:logistics_supply_app/screens/route_selection_screen.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/utils/string_extensions.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService _authService = AuthService();
  late final DataService _dataService;
  // removed unused _currentUser

  static const Map<String, Color> _statusColors = {
    'total': Colors.indigo,
    'pending_options': Colors.orange,
    'route_found': Colors.green,
    'mock_route_used': Colors.blueGrey,
    'simulated_route_used': Colors.blue,
    'booked': Colors.purple,
    'cancelled': Colors.red,
  };

  static const Map<String, IconData> _statusIcons = {
    'total': Icons.poll,
    'pending_options': Icons.hourglass_empty,
    'route_found': Icons.check_circle,
    'mock_route_used': Icons.science,
    'simulated_route_used': Icons.timeline,
    'booked': Icons.done_all,
    'cancelled': Icons.cancel,
  };

  static const Map<String, IconData> _transportModeIcons = {
    'Road': Icons.local_shipping,
    'Flight': Icons.flight,
    'Train': Icons.train,
    'Seaway': Icons.directions_boat,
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
      appBar: AppBar(
        title: const Text('Dashboard'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Theme.of(context).primaryColor.withOpacity(0.8),
              Theme.of(context).colorScheme.secondary.withOpacity(0.8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome Message Section
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).colorScheme.primary.withOpacity(0.9),
                      Theme.of(context).colorScheme.secondary.withOpacity(0.9),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      spreadRadius: 2,
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      child: Text(
                        userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hello, $userName!',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Welcome to your logistics management dashboard.',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: Colors.white.withOpacity(0.8),
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Shipment Summary Section
              Text(
                'Shipment Summary',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
              ),
              const SizedBox(height: 15),
              StreamBuilder<Map<String, int>>(
                stream: _dataService.getShipmentStatusCounts(userId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Text('Error loading summary: ${snapshot.error}', style: const TextStyle(color: Colors.red));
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
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.4,
                    ),
                    itemCount: displayStatuses.length,
                    itemBuilder: (context, index) {
                      final statusKey = displayStatuses[index];
                      final count = counts[statusKey] ?? 0;
                      final String displayText = statusKey.replaceAll('_', ' ').toTitleCase();
                      final Color cardColor = _statusColors[statusKey] ?? Colors.grey;
                      final IconData cardIcon = _statusIcons[statusKey] ?? Icons.info_outline;

                      return Card(
                        elevation: 6,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(10.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Icon(cardIcon, size: 28, color: cardColor),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      displayText,
                                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: cardColor,
                                          ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  count.toString(),
                                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: cardColor,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 30),

              // Recent Shipments Section
              Text(
                'Recent Shipments',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
              ),
              const SizedBox(height: 15),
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'ID: ${shipment.id?.substring(0, 6)}...',
                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.black87),
                                    ),
                                    Row(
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
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: statusColor.withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(statusIcon, size: 16, color: statusColor),
                                              const SizedBox(width: 6),
                                              Text(
                                                shipment.status.replaceAll('_', ' ').toCapitalized(),
                                                style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.w600),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const Divider(height: 20, thickness: 1, color: Colors.black12),
                                Row(
                                  children: [
                                    Icon(Icons.location_on, size: 20, color: Theme.of(context).primaryColor),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text('${shipment.originCountryName} to ${shipment.destinationCountryName}', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.black87))),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(modeIcon, size: 20, color: Theme.of(context).primaryColor),
                                    const SizedBox(width: 8),
                                    Text('Mode: $modeOfTransport', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black87)),
                                    const SizedBox(width: 20),
                                    Icon(Icons.calendar_today, size: 20, color: Theme.of(context).primaryColor),
                                    const SizedBox(width: 8),
                                    Text(shipment.createdAt.toLocal().toIso8601String().split('T')[0], style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black87)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 30),

              // Quick Actions Section
              Text(
                'Quick Actions',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushNamed('/new_shipment');
                      },
                      icon: const Icon(Icons.add_circle_outline),
                      label: const Text('New Shipment'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(context).colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 6,
                        textStyle: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushNamed('/my_shipments');
                      },
                      icon: const Icon(Icons.list_alt),
                      label: const Text('View All'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.secondary,
                        foregroundColor: Theme.of(context).colorScheme.onSecondary,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 6,
                        textStyle: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}