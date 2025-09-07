// lib/screens/past_shipment_screen.dart
import 'package:flutter/material.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/services/auth_service.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:logistics_supply_app/screens/route_selection_screen.dart';
// removed unused imports

class PastShipmentScreen extends StatefulWidget {
  const PastShipmentScreen({super.key});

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

  /* ---------- overrides ---------- */
  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() => _searchQuery = _searchController.text));
  }

  @override
  void dispose() {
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
    if (uid == null) {
      return const Center(child: Text('Please log in to view your shipments.'));
    }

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
                controller: _searchController,
                decoration: InputDecoration(
                  labelText: 'Search Shipments',
                  hintText: 'Origin, Destination, ID …',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () => _searchController.clear(),
                        )
                      : null,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.white,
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
                      const Text('Filter Shipments',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      DropdownButtonFormField<String>(
                        value: _selectedModeFilter,
                        decoration: const InputDecoration(labelText: 'Filter by Mode'),
                        items: _transportModesForFilter
                            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedModeFilter = v),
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
                            label: const Text('Clear Dates'),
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
                  searchQuery: _searchQuery,
                ),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  
                  // Filter the list in memory by mode of transport
                  List<Shipment> shipments = snapshot.data ?? [];
                  if (_selectedModeFilter != 'All') {
                      shipments = shipments.where((s) => s.routeSegments.any((seg) => seg.modeOfTransport == _selectedModeFilter)).toList();
                  }

                  if (shipments.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inbox, size: 100, color: Colors.grey.shade400),
                          const SizedBox(height: 20),
                          const Text('No shipments found yet!'),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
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
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: Icon(
                            _transportModeIcons[firstMode] ?? Icons.help_outline,
                            color: statusColor,
                          ),
                          title: Text(
                            'ID: ${s.id?.substring(0, 8)}...',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${s.originCountryName} → ${s.destinationCountryName}'),
                              const SizedBox(height: 2),
                              Text('Volume: ${s.volumeCubicMeters} m³'),
                              const SizedBox(height: 2),
                              Text('Modes: $modes'),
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
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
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
