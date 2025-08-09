import 'package:flutter/material.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/services/auth_service.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:logistics_supply_app/screens/route_selection_screen.dart';
import 'package:logistics_supply_app/utils/string_extensions.dart';

// Removed the import for route_segment.dart to fix the ambiguous import error.
// The Shipment model already handles the RouteSegment data.

class PastShipmentScreen extends StatefulWidget {
  const PastShipmentScreen({super.key});

  @override
  State<PastShipmentScreen> createState() => _PastShipmentScreenState();
}

class _PastShipmentScreenState extends State<PastShipmentScreen> {
  final AuthService _authService = AuthService();
  late final DataService _dataService;

  // Filter state variables
  String? _selectedModeFilter = 'All';
  DateTime? _selectedStartDate;
  DateTime? _selectedEndDate;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = ''; 

  static const Map<String, Color> _statusColors = {
    'pending_options': Colors.orange,
    'route_found': Colors.green,
    'mock_route_used': Colors.blueGrey,
    'simulated_route_used': Colors.blue,
    'booked': Colors.purple,
    'cancelled': Colors.red,
    'delivered': Colors.green,
  };

  static const Map<String, IconData> _statusIcons = {
    'pending_options': Icons.hourglass_empty,
    'route_found': Icons.check_circle,
    'mock_route_used': Icons.science,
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

  @override
  void initState() {
    super.initState();
    _dataService = DataService(appId: DefaultFirebaseOptions.currentPlatform.appId);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).primaryColor,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).primaryColor,
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _selectedStartDate = picked;
          if (_selectedEndDate != null && _selectedStartDate!.isAfter(_selectedEndDate!)) {
            _selectedEndDate = _selectedStartDate;
          }
        } else {
          _selectedEndDate = picked;
          if (_selectedStartDate != null && _selectedEndDate!.isBefore(_selectedStartDate!)) {
            _selectedStartDate = _selectedEndDate;
          }
        }
      });
    }
  }

  void _clearDateFilters() {
    setState(() {
      _selectedStartDate = null;
      _selectedEndDate = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final userId = _authService.getCurrentUserId();

    if (userId == null) {
      return const Center(child: Text('Please log in to view your shipments.'));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Shipments'),
        centerTitle: true,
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
        child: Column(
          children: [
            // NEW: Search Bar
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextFormField(
                controller: _searchController,
                decoration: InputDecoration(
                  labelText: 'Search Shipments',
                  hintText: 'Search by Origin, Destination, or ID',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                          },
                        )
                      : null,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.white,
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 0),
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Filter Shipments',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
                      ),
                      const SizedBox(height: 15),
                      // Mode Filter Dropdown
                      DropdownButtonFormField<String>(
                        value: _selectedModeFilter,
                        decoration: InputDecoration(
                          labelText: 'Filter by Mode',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          prefixIcon: const Icon(Icons.compare_arrows),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                        ),
                        items: _transportModesForFilter.map((String mode) {
                          return DropdownMenuItem<String>(
                            value: mode,
                            child: Text(mode),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedModeFilter = newValue;
                          });
                        },
                      ),
                      const SizedBox(height: 15),
                      // Date Range Filters
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _selectDate(context, true),
                              icon: const Icon(Icons.calendar_today),
                              label: Text(
                                _selectedStartDate == null
                                    ? 'Start Date'
                                    : 'Start: ${_selectedStartDate!.toLocal().toIso8601String().split('T')[0]}',
                                textAlign: TextAlign.center,
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                foregroundColor: Theme.of(context).primaryColor,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 12),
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
                                    : 'End: ${_selectedEndDate!.toLocal().toIso8601String().split('T')[0]}',
                                textAlign: TextAlign.center,
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                foregroundColor: Theme.of(context).primaryColor,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 12),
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
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.red.shade700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            
            Expanded(
              child: StreamBuilder<List<Shipment>>(
                // NOTE: The 'modeOfTransport' filter parameter is commented out here
                // as the backend DataService needs to be updated to support filtering 
                // by the modes within the new 'routeSegments' list. This prevents
                // a compile error for now.
                stream: _dataService.getUserShipments(
                  userId,
                  startDate: _selectedStartDate,
                  endDate: _selectedEndDate,
                  // modeOfTransport: _selectedModeFilter,
                  searchQuery: _searchQuery,
                ),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    debugPrint('Error loading shipments: ${snapshot.error}');
                    return Center(
                      child: Text(
                        'Error loading shipments: ${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red),
                      ),
                    );
                  }

                  final shipments = snapshot.data ?? [];

                  if (shipments.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.inbox,
                            size: 100,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'No shipments found yet!',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: Colors.grey.shade600,
                                ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Try adjusting your filters, search term, or adding a new shipment request.',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: Colors.grey.shade500,
                                ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 0),
                    itemCount: shipments.length,
                    itemBuilder: (context, index) {
                      final shipment = shipments[index];
                      final statusColor = _statusColors[shipment.status] ?? Colors.grey;
                      final statusIcon = _statusIcons[shipment.status] ?? Icons.info;
                      
                      // Get the summary of modes from the routeSegments list
                      final String modesSummary = shipment.routeSegments.isNotEmpty
                          ? shipment.routeSegments.map((s) => s.modeOfTransport).join(' -> ')
                          : 'Unknown';
                          
                      // Get the icon for the first mode of transport
                      final modeIcon = shipment.routeSegments.isNotEmpty
                          ? _transportModeIcons[shipment.routeSegments.first.modeOfTransport] ?? Icons.help_outline
                          : Icons.help_outline;

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 10),
                        elevation: 6,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        child: InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => RouteSelectionScreen(shipment: shipment),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Shipment ID: ${shipment.id?.substring(0, 8)}...',
                                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                    // Status Badge
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: statusColor.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(statusIcon, size: 16, color: statusColor),
                                          const SizedBox(width: 5),
                                          Text(
                                            shipment.status.replaceAll('_', ' ').toCapitalized(),
                                            style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 20, thickness: 1),
                                _buildInfoRow(context, Icons.location_on, 'Origin:', shipment.originCountryName),
                                _buildInfoRow(context, Icons.flag, 'Destination:', shipment.destinationCountryName),
                                // Display modes from the new routeSegments list
                                _buildInfoRow(context, modeIcon, 'Modes:', modesSummary),
                                _buildInfoRow(context, Icons.square_foot, 'Volume:', '${shipment.volumeCubicMeters} m³'),
                                _buildInfoRow(context, Icons.calendar_today, 'Date:', shipment.createdAt.toLocal().toIso8601String().split('T')[0]),
                                
                                const SizedBox(height: 20),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (context) => RouteSelectionScreen(shipment: shipment),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.arrow_forward_ios, size: 18),
                                    label: const Text('View Details'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Theme.of(context).colorScheme.secondary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      elevation: 3,
                                    ),
                                  ),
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Theme.of(context).primaryColor),
          const SizedBox(width: 10),
          Text(
            title,
            style: TextStyle(fontWeight: FontWeight.w500, color: Colors.grey.shade600, fontSize: 15),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}
