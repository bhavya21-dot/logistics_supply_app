// lib/screens/shipment_input_screen.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/models/route_segment.dart';
import 'package:logistics_supply_app/services/auth_service.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/services/geo_coding_services.dart';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ShipmentInputScreen extends StatefulWidget {
  const ShipmentInputScreen({super.key});

  @override
  State<ShipmentInputScreen> createState() => _ShipmentInputScreenState();
}

class _ShipmentInputScreenState extends State<ShipmentInputScreen> {
  final _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();
  late final DataService _dataService;
  

  final String _googleGeocodingApiKey = dotenv.env['GOOGLE_GEOCODING_API_KEY'] ?? '';
  final List<_SegmentData> _routeSegmentsData = [];
  final TextEditingController _shipmentVolumeController = TextEditingController();
  String _selectedRoutePreference = 'Shortest Path';
  String _shipmentScope = 'Global'; // 'Global' or 'India Metros'

  bool _isLoading = false;

  static const List<String> _countrySuggestions = [
    'United States', 'Canada', 'Mexico', 'Brazil', 'Argentina', 'United Kingdom',
    'France', 'Germany', 'Italy', 'Spain', 'Netherlands', 'Sweden', 'Norway',
    'China', 'India', 'Japan', 'Australia', 'New Zealand', 'South Africa',
    'Nigeria', 'Egypt', 'United Arab Emirates', 'Saudi Arabia', 'Singapore',
    'Malaysia', 'Indonesia', 'Thailand', 'Vietnam', 'Philippines', 'South Korea',
    'Russia', 'Turkey', 'Israel', 'Colombia', 'Peru', 'Chile', 'Pakistan',
    'Bangladesh', 'Iran', 'Ukraine', 'Poland', 'Belgium', 'Switzerland',
    'Austria', 'Portugal', 'Greece', 'Ireland', 'Denmark', 'Finland',
    'Czech Republic', 'Hungary', 'Romania', 'Croatia', 'Serbia', 'Bulgaria',
    'Kenya', 'Ghana', 'Algeria', 'Morocco', 'Tunisia', 'Ethiopia',
    'Democratic Republic of the Congo', 'Tanzania', 'Uganda', 'Angola',
    'Mozambique', 'Madagascar', 'Cameroon', 'Côte d\'Ivoire', 'Niger',
    'Burkina Faso', 'Mali', 'Senegal', 'Guinea', 'Rwanda', 'Somalia', 'Chad',
    'Zimbabwe', 'Zambia', 'Dominican Republic', 'Cuba', 'Haiti', 'Guatemala',
    'Honduras', 'El Salvador', 'Nicaragua', 'Costa Rica', 'Panama', 'Venezuela',
    'Ecuador', 'Bolivia', 'Paraguay', 'Uruguay', 'Kazakhstan', 'Uzbekistan',
    'Afghanistan', 'Syria', 'Iraq', 'Yemen', 'Oman', 'Qatar', 'Bahrain',
    'Kuwait', 'Lebanon', 'Jordan', 'Palestine', 'Sri Lanka', 'Nepal',
    'Myanmar', 'Cambodia', 'Laos', 'Mongolia', 'North Korea', 'Fiji',
    'Papua New Guinea', 'Solomon Islands', 'Vanuatu', 'New Caledonia',
    'French Polynesia',
  ];

  static const List<String> _transportModes = ['Road', 'Flight', 'Train', 'Seaway'];
  static const Map<String, IconData> _transportModeIcons = {
    'Road': Icons.local_shipping,
    'Flight': Icons.flight,
    'Train': Icons.train,
    'Seaway': Icons.directions_boat,
  };
  
  static const List<String> _routePreferences = ['Shortest Path', 'Safest Path'];

  static const List<String> _indiaMetroCities = [
    'Mumbai', 'Delhi', 'Bengaluru', 'Kolkata', 'Chennai', 'Hyderabad', 'Pune',
    'Ahmedabad', 'Jaipur', 'Surat', 'Lucknow', 'Kanpur', 'Nagpur', 'Indore',
    'Thane', 'Bhopal', 'Visakhapatnam', 'Patna', 'Vadodara', 'Ghaziabad',
  ];

  Iterable<String> _getPlaceSuggestions(String query) {
    final source = _shipmentScope == 'India Metros' ? _indiaMetroCities : _countrySuggestions;
    return source.where((c) => c.toLowerCase().contains(query.toLowerCase()));
  }

  @override
  void initState() {
    super.initState();
    _dataService = DataService(appId: DefaultFirebaseOptions.currentPlatform.appId);
    _addSegment();
    _addSegment();
  }

  @override
  void dispose() {
    _shipmentVolumeController.dispose();
    for (final seg in _routeSegmentsData) {
      seg.originController.dispose();
      seg.destinationController.dispose();
    }
    super.dispose();
  }

  void _showMessage(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /* ---------- segment helpers ---------- */

  void _addSegment() {
    setState(() {
      final newSegment = _SegmentData();
      if (_routeSegmentsData.isNotEmpty) {
        final previousSegment = _routeSegmentsData.last;
        newSegment.originController.text = previousSegment.destinationController.text;
      }
      _routeSegmentsData.add(newSegment);
    });
  }

  void _removeSegment(int index) {
    if (index >= 0 && index < _routeSegmentsData.length && _routeSegmentsData.length > 1) {
      setState(() {
        final removed = _routeSegmentsData.removeAt(index);
        removed.originController.dispose();
        removed.destinationController.dispose();

        // Update chain after removal
        _updateSegmentChain();
      });
    }
  }

  void _updateSegmentChain() {
    for (int i = 1; i < _routeSegmentsData.length; i++) {
      _routeSegmentsData[i].originController.text = _routeSegmentsData[i - 1].destinationController.text;
    }
  }

  void _onDestinationChanged(int segmentIndex, String destination) {
    setState(() {
      _routeSegmentsData[segmentIndex].destinationController.text = destination;
      
      // Update all subsequent segments' origins
      for (int i = segmentIndex + 1; i < _routeSegmentsData.length; i++) {
        _routeSegmentsData[i].originController.text = destination;
      }
    });
  }

  /* ---------- submission ---------- */

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371e3; // metres
    final phi1 = lat1 * pi / 180; // φ, λ in radians
    final phi2 = lat2 * pi / 180;
    final deltaPhi = (lat2 - lat1) * pi / 180;
    final deltaLambda = (lon2 - lon1) * pi / 180;

    final a = sin(deltaPhi / 2) * sin(deltaPhi / 2) +
        cos(phi1) * cos(phi2) *
            sin(deltaLambda / 2) * sin(deltaLambda / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return R * c; // in meters
  }

  Future<void> _submitShipmentRequest() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_googleGeocodingApiKey.isEmpty) {
      _showMessage('Google Geocoding API key is missing. Please check your .env file.', isError: true);
      return;
    }

    final volume = double.tryParse(_shipmentVolumeController.text);
    if (volume == null || volume <= 0) {
      _showMessage('Please enter a valid positive volume.', isError: true);
      return;
    }

    if (_routeSegmentsData.isEmpty) {
      _showMessage('Please add at least one route segment.', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final uid = _authService.getCurrentUserId();
      if (uid == null) {
        _showMessage('User not logged in.', isError: true);
        return;
      }

      final geo = GeocodingService(_googleGeocodingApiKey);
      final segments = <RouteSegment>[];

      String qualifyAddress(String name) {
        final trimmed = name.trim();
        if (_shipmentScope == 'India Metros') {
          return '$trimmed, India';
        }
        return trimmed;
      }

      final allPlaces = <String>{};
      for (final seg in _routeSegmentsData) {
        allPlaces.add(qualifyAddress(seg.originController.text));
        allPlaces.add(qualifyAddress(seg.destinationController.text));
      }
      
      final Map<String, Map<String, double>> geocodedData = {};
      for (final place in allPlaces) {
        final coords = await geo.getCoordinatesForAddress(place);
        if (coords != null) {
          geocodedData[place] = coords;
        } else {
          throw Exception('Failed to geocode address: $place');
        }
      }

      for (final seg in _routeSegmentsData) {
        final startCountry = seg.originController.text.trim();
        final endCountry = seg.destinationController.text.trim();
        final mode = seg.modeOfTransport!;

        final startCoords = geocodedData[qualifyAddress(startCountry)];
        final endCoords = geocodedData[qualifyAddress(endCountry)];

        if (startCoords == null || endCoords == null) {
          throw Exception('Missing geocoded data for one or more countries.');
        }

        final distance = _calculateDistance(
          startCoords['latitude']!,
          startCoords['longitude']!,
          endCoords['latitude']!,
          endCoords['longitude']!,
        );

        final newSegment = RouteSegment(
          startCountryName: startCountry,
          endCountryName: endCountry,
          providerName: 'Simulated Provider',
          providerId: 'sim_001',
          routeDescription: 'straight_line_polyline',
          estimatedCost: distance * 0.001,
          estimatedTurns: 0,
          estimatedDeliveryTime: DateTime.now().add(Duration(days: (distance / 1000).round())),
          modeOfTransport: mode,
          startLocation: startCoords,
          endLocation: endCoords,
          distance: distance,
        );
        segments.add(newSegment);
      }

      final originCountry = _routeSegmentsData.first.originController.text.trim();
      final destinationCountry = _routeSegmentsData.last.destinationController.text.trim();
      
      final shipmentOrigin = geocodedData[qualifyAddress(originCountry)];
      final shipmentDestination = geocodedData[qualifyAddress(destinationCountry)];
      
      if (shipmentOrigin == null || shipmentDestination == null) {
        throw Exception('Failed to get coordinates for the shipment origin or destination.');
      }
      
      final shipment = Shipment(
        userId: uid,
        originCountryName: originCountry,
        origin: shipmentOrigin,
        destinationCountryName: destinationCountry,
        destination: shipmentDestination,
        volumeCubicMeters: volume,
        createdAt: DateTime.now(),
        status: 'pending_options',
        routePreference: _selectedRoutePreference,
        shipmentScope: _shipmentScope,
        availableRoutes: AvailableRoutes(
          shortestPath: segments,
          safestPath: segments, // This will be updated by the backend
        ),
      );

      // Debug: Print what we're about to save
      print('DEBUG: Shipment to save:');
      print('  - Segments count: ${segments.length}');
      print('  - First segment: ${segments.isNotEmpty ? segments.first.toMap() : 'NO_SEGMENTS'}');
      print('  - AvailableRoutes: ${shipment.availableRoutes != null ? 'NOT_NULL' : 'NULL'}');
      print('  - Shipment toMap: ${shipment.toMap()}');

      await _dataService.addShipment(shipment);
      _showMessage('Shipment created!');
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      _showMessage('Error: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /* ---------- UI helpers ---------- */
  
  Widget _buildCountryAutocomplete({
    required TextEditingController controller,
    required String label,
    required bool enabled,
    required void Function(String) onCountrySelected,
    required int index,
  }) {
    return Autocomplete<String>(
      optionsBuilder: (t) => _getPlaceSuggestions(t.text),
      onSelected: onCountrySelected,
      fieldViewBuilder: (ctx, ctrl, fn, submit) {
        // Sync the autocomplete controller with our segment controller
        ctrl.text = controller.text;
        ctrl.selection = controller.selection;
        
        return TextFormField(
          controller: ctrl,
          focusNode: fn,
          enabled: enabled,
          decoration: InputDecoration(
            labelText: _shipmentScope == 'India Metros' ? label.replaceAll('Country', 'City') : label,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            prefixIcon: const Icon(Icons.flag),
            filled: true,
            fillColor: enabled ? Colors.grey.shade50 : Colors.grey.shade300,
          ),
          validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
          onChanged: (value) {
            // Keep our controller in sync
            controller.text = value;
            if (label.contains('Destination')) {
              onCountrySelected(value);
            }
          },
        );
      },
    );
  }

  Widget _buildModeDropdown(_SegmentData seg) {
    return DropdownButtonFormField<String>(
      value: seg.modeOfTransport,
      decoration: InputDecoration(
        labelText: 'Mode of Transport',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        prefixIcon: seg.modeOfTransport != null ? Icon(_transportModeIcons[seg.modeOfTransport]) : null,
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
      items: _transportModes.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
      onChanged: (v) => setState(() => seg.modeOfTransport = v),
      validator: (v) => v == null ? 'Required' : null,
    );
  }

  Widget _buildSegmentCard(_SegmentData seg, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Segment ${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                if (_routeSegmentsData.length > 1)
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _removeSegment(index),
                  ),
              ],
            ),
            const Divider(),
            _buildCountryAutocomplete(
              controller: seg.originController,
              label: 'Origin Country',
              enabled: index == 0, // Only first segment can change origin
              onCountrySelected: (String countryName) {
                // This won't be called for origins since they're disabled (except first)
                seg.originController.text = countryName;
              },
              index: index,
            ),
            const SizedBox(height: 12),
            _buildCountryAutocomplete(
              controller: seg.destinationController,
              label: 'Destination Country',
              enabled: true,
              onCountrySelected: (String countryName) {
                _onDestinationChanged(index, countryName);
              },
              index: index,
            ),
            const SizedBox(height: 12),
            _buildModeDropdown(seg),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Shipment')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      value: _shipmentScope,
                      decoration: InputDecoration(
                        labelText: 'Shipment Scope',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Icons.public),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Global', child: Text('Global')),
                        DropdownMenuItem(value: 'India Metros', child: Text('India Metros')),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          _shipmentScope = v;
                          // reset segments to avoid mixed data
                          for (final seg in _routeSegmentsData) {
                            seg.originController.dispose();
                            seg.destinationController.dispose();
                          }
                          _routeSegmentsData.clear();
                          _addSegment();
                          _addSegment();
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _shipmentVolumeController,
                      decoration: const InputDecoration(
                        labelText: 'Volume (m³)',
                        prefixIcon: Icon(Icons.square_foot),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedRoutePreference,
                      decoration: InputDecoration(
                        labelText: 'Route Preference',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Icons.alt_route),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      items: _routePreferences.map((String preference) {
                        return DropdownMenuItem<String>(
                          value: preference,
                          child: Text(preference),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          _selectedRoutePreference = newValue!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    ListView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      shrinkWrap: true,
                      itemCount: _routeSegmentsData.length,
                      itemBuilder: (_, i) => _buildSegmentCard(_routeSegmentsData[i], i),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _addSegment,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Segment'),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _submitShipmentRequest,
                        child: const Text('Create Shipment'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _SegmentData {
  String? modeOfTransport = 'Road';
  final TextEditingController originController = TextEditingController();
  final TextEditingController destinationController = TextEditingController();
}