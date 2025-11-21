// lib/screens/past_shipment_screen.dart
import 'package:flutter/material.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/services/auth_service.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:logistics_supply_app/screens/route_selection_screen.dart';
import 'package:logistics_supply_app/utils/currency_formatter.dart';

class PastShipmentScreen extends StatefulWidget {
  final String? statusFilter;
  
  const PastShipmentScreen({super.key, this.statusFilter});

  @override
  State<PastShipmentScreen> createState() => _PastShipmentScreenState();
}

class _PastShipmentScreenState extends State<PastShipmentScreen> {
  final AuthService _authService = AuthService();
  late final DataService _dataService =
      DataService(appId: DefaultFirebaseOptions.currentPlatform.appId);

  /* ---------- filters ---------- */
  String? _selectedModeFilter = 'All';
  DateTime? _selectedStartDate;
  DateTime? _selectedEndDate;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _statusFilter;

  /* ---------- UI helpers ---------- */
  static const Map<String, Color> _statusColors = {
    'pending_options': Colors.orange,
    'route_found': Colors.green,
    'simulated_route_used': Colors.blue,
    'booked': Colors.purple,
    'cancelled': Colors.red,
    'delivered': Colors.green,
  };
  static const Map<String, IconData> _statusIcons = {
    'pending_options': Icons.hourglass_empty,
    'route_found': Icons.check_circle,
    'simulated_route_used': Icons.timeline,
    'booked': Icons.done_all,
    'cancelled': Icons.cancel,
    'delivered': Icons.check_box,
  };
  static const Map<String, IconData> _transportModeIcons = {
    'Road': Icons.local_shipping,
    'Flight': Icons.flight,
    'Train': Icons.train,
    'Seaway': Icons.directions_boat,
  };
  static const List<String> _transportModesForFilter = [
    'All',
    'Road',
    'Flight',
    'Train',
    'Seaway',
  ];

  /* ---------- search listener function ---------- */
  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text;
    });
  }

  /* ---------- overrides ---------- */
  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _statusFilter = widget.statusFilter;
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  /* ---------- date pickers ---------- */
  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        isStartDate ? _selectedStartDate = picked : _selectedEndDate = picked;
      });
    }
  }

  void _clearDateFilters() =>
      setState(() => _selectedStartDate = _selectedEndDate = null);

  /* ---------- UI ---------- */
  @override
  Widget build(BuildContext context) {
    final uid = _authService.getCurrentUserId();
    print('PastShipmentScreen: Building screen, user ID: $uid');
    if (uid == null) {
      print('PastShipmentScreen: User not logged in');
      return const Center(child: Text('Please log in to view your shipments.'));
    }

    print('PastShipmentScreen: User is logged in, getting shipments for user: $uid');
    print('PastShipmentScreen: Status filter: $_statusFilter');

    return Scaffold(
      appBar: AppBar(title: const Text('My Shipments'), centerTitle: true),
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
        child: Column(
          children: [
            /* search bar */
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextFormField(
                key: const ValueKey('search_field'),
                controller: _searchController,
                decoration: const InputDecoration(
                  labelText: 'Search Shipments',
                  hintText: 'Origin, Destination, ID …',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: null, // Will be set dynamically
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            /* filters */
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Filter Shipments',
                        style: TextStyle(
                          fontWeight: FontWeight.w700, 
                          fontSize: 18,
                          color: Color(0xFF37474F),
                        ),
                      ),
                      DropdownButtonFormField<String>(
                        value: _selectedModeFilter,
                        decoration: const InputDecoration(
                          labelText: 'Filter by Mode',
                          border: OutlineInputBorder(),
                        ),
                        items: _transportModesForFilter
                            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) {
                          // CRITICAL: Only setState if value actually changed to prevent unnecessary rebuilds
                          if (_selectedModeFilter != v) {
                            setState(() => _selectedModeFilter = v);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _selectDate(context, true),
                              icon: const Icon(Icons.calendar_today),
                              label: Text(
                                _selectedStartDate == null
                                    ? 'Start Date'
                                    : 'Start: ${_selectedStartDate!.toIso8601String().split('T')[0]}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _selectDate(context, false),
                              icon: const Icon(Icons.calendar_today),
                              label: Text(
                                _selectedEndDate == null
                                    ? 'End Date'
                                    : 'End: ${_selectedEndDate!.toIso8601String().split('T')[0]}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_selectedStartDate != null || _selectedEndDate != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: _clearDateFilters,
                            icon: const Icon(Icons.clear, size: 18),
                            label: const Text(
                              'Clear Dates',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            /* list */
            Expanded(
              child: StreamBuilder<List<Shipment>>(
                stream: _dataService.getUserShipments(
                  uid,
                  startDate: _selectedStartDate,
                  endDate: _selectedEndDate,
                  modeOfTransport: _selectedModeFilter,
                  searchQuery: _searchQuery,
                  status: _statusFilter,
                ),
                builder: (context, snapshot) {
                  print('PastShipmentScreen: StreamBuilder state: ${snapshot.connectionState}');
                  print('PastShipmentScreen: StreamBuilder has data: ${snapshot.hasData}');
                  print('PastShipmentScreen: StreamBuilder has error: ${snapshot.hasError}');
                  
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    print('PastShipmentScreen: Showing loading indicator');
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    print('PastShipmentScreen: Error occurred: ${snapshot.error}');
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
                  
                  List<Shipment> shipments = snapshot.data ?? [];
                  print('PastShipmentScreen: Received ${shipments.length} shipments');

                  if (shipments.isEmpty) {
                    print('PastShipmentScreen: No shipments found, showing empty state');
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inbox, size: 100, color: Colors.grey.shade400),
                          const SizedBox(height: 20),
                          const Text(
                            'No shipments found yet!',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                              color: Color(0xFF546E7A),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  print('PastShipmentScreen: Displaying ${shipments.length} shipments');
                  return ListView.builder(
                    key: const ValueKey('shipments_list'),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: shipments.length,
                    itemBuilder: (_, i) {
                      final s = shipments[i];
                      final modes = s.routeSegments.isEmpty
                          ? 'Unknown'
                          : s.routeSegments.map((e) => e.modeOfTransport).join(' → ');
                      
                      final firstMode = s.routeSegments.isNotEmpty ? s.routeSegments.first.modeOfTransport : 'Road';
                      final statusColor = _statusColors[s.status] ?? Colors.grey;
                      final statusIcon = _statusIcons[s.status] ?? Icons.info;
                      
                      return Card(
                        // CRITICAL: Add stable key for each list item to prevent flickering
                        key: ValueKey('shipment_${s.id}'),
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: Icon(
                            _transportModeIcons[firstMode] ?? Icons.help_outline,
                            color: statusColor,
                          ),
                          title: Text(
                            'ID: ${s.id?.substring(0, 8)}...',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: Color(0xFF37474F),
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${s.originCountryName} → ${s.destinationCountryName}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: Color(0xFF37474F),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Volume: ${s.volumeCubicMeters} m³',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: Color(0xFF546E7A),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Modes: $modes',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: Color(0xFF546E7A),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade200,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      s.shipmentScope,
                                      style: const TextStyle(
                                        fontSize: 12, 
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF37474F),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: IconButton(
                            icon: Icon(statusIcon),
                            color: statusColor,
                            onPressed: () {},
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => RouteSelectionScreen(shipment: s),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}