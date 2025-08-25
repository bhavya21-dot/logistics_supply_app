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
  late final GeocodingService _geocodingService;

  final String _googleGeocodingApiKey = dotenv.env['GOOGLE_GEOCODING_API_KEY'] ?? '';
  final List<_SegmentData> _routeSegmentsData = [];
  final TextEditingController _shipmentVolumeController = TextEditingController();
  String _selectedRoutePreference = 'Shortest Path';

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

  @override
  void initState() {
    super.initState();
    _dataService = DataService(appId: DefaultFirebaseOptions.currentPlatform.appId);
    _geocodingService = GeocodingService(_googleGeocodingApiKey);
    _addSegment();
    _addSegment();
  }

  // Set up listener for destination text changes to cascade to next segment
  void _setupDestinationListener(int segmentIndex) {
    if (segmentIndex < 0 || segmentIndex >= _routeSegmentsData.length) return;
    
    _routeSegmentsData[segmentIndex].destinationController.addListener(() {
      _onDestinationTextChanged(segmentIndex);
    });
  }

  // Handle destination text changes and cascade to next segment
  void _onDestinationTextChanged(int segmentIndex) {
    if (segmentIndex < _routeSegmentsData.length - 1) {
      final newDestination = _routeSegmentsData[segmentIndex].destinationController.text;
      if (_routeSegmentsData[segmentIndex + 1].originController.text != newDestination) {
        _routeSegmentsData[segmentIndex + 1].originController.text = newDestination;
      }
    }
  }

  @override
  void dispose() {
    _shipmentVolumeController.dispose();
    for (final seg in _routeSegmentsData) {
      // Remove listeners before disposing
      seg.destinationController.removeListener(() => _onDestinationTextChanged(_routeSegmentsData.indexOf(seg)));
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
      
      // Set up listener for the new segment's destination controller
      _setupDestinationListener(_routeSegmentsData.length - 1);
    });
  }

  void _removeSegment(int index) {
    if (index >= 0 && index < _routeSegmentsData.length) {
      setState(() {
        final removed = _routeSegmentsData.removeAt(index);
        // Remove listeners before disposing
        removed.destinationController.removeListener(() => _onDestinationTextChanged(index));
        removed.originController.dispose();
        removed.destinationController.dispose();
        
        // Update the chain after removal
        _updateSegmentChain();
      });
    }
  }

  // Helper method to update the segment chain
  void _updateSegmentChain() {
    for (int i = 1; i < _routeSegmentsData.length; i++) {
      _routeSegmentsData[i].originController.text = 
          _routeSegmentsData[i - 1].destinationController.text;
    }
  }

  /* ---------- submission ---------- */

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371e3;
    final phi1 = lat1 * pi / 180;
    final phi2 = lat2 * pi / 180;
    final deltaPhi = (lat2 - lat1) * pi / 180;
    final deltaLambda = (lon2 - lon1) * pi / 180;

    final a = sin(deltaPhi / 2) * sin(deltaPhi / 2) +
        cos(phi1) * cos(phi2) *
            sin(deltaLambda / 2) * sin(deltaLambda / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return R * c;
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

      final allCountries = <String>{};
      for (final seg in _routeSegmentsData) {
        allCountries.add(seg.originController.text.trim());
        allCountries.add(seg.destinationController.text.trim());
      }
      
      final Map<String, Map<String, double>> geocodedData = {};
      for (final country in allCountries) {
        final coords = await geo.getCoordinatesForAddress(country);
        if (coords != null) {
          geocodedData[country] = coords;
        } else {
          throw Exception('Failed to geocode address: $country');
        }
      }

      for (final seg in _routeSegmentsData) {
        final startCountry = seg.originController.text.trim();
        final endCountry = seg.destinationController.text.trim();
        final mode = seg.modeOfTransport!;

        final startCoords = geocodedData[startCountry];
        final endCoords = geocodedData[endCountry];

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
      
      final shipmentOrigin = geocodedData[originCountry];
      final shipmentDestination = geocodedData[destinationCountry];
      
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
        routeSegments: segments,
      );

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
  
  static const List<String> _routePreferences = ['Shortest Path', 'Safest Path'];

  Widget _buildCountryAutocomplete({
    required TextEditingController controller,
    required String label,
    required bool enabled,
    int? segmentIndex,
  }) {
    return Autocomplete<String>(
      optionsBuilder: (t) => _countrySuggestions.where(
        (c) => c.toLowerCase().contains(t.text.toLowerCase()),
      ),
      onSelected: (c) {
        controller.text = c;
        // Trigger the text change listener manually for autocomplete selections
        if (segmentIndex != null && label.contains('Destination')) {
          _onDestinationTextChanged(segmentIndex);
        }
      },
      fieldViewBuilder: (ctx, textController, fn, submit) => TextFormField(
        controller: enabled ? textController : controller,
        focusNode: fn,
        enabled: enabled,
        readOnly: !enabled,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          prefixIcon: const Icon(Icons.flag),
          filled: true,
          fillColor: enabled ? Colors.grey.shade50 : Colors.grey.shade300,
        ),
        validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
        onChanged: enabled ? (value) {
          controller.text = value;
          if (segmentIndex != null && label.contains('Destination')) {
            _onDestinationTextChanged(segmentIndex);
          }
        } : null,
      ),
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
              enabled: index == 0, // Only first segment origin is editable
            ),
            const SizedBox(height: 12),
            _buildCountryAutocomplete(
              controller: seg.destinationController,
              label: 'Destination Country',
              enabled: true,
              segmentIndex: index,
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
                        prefixIcon: Icon(Icons.alt_route),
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