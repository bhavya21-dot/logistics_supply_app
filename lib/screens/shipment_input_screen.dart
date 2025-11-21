// lib/screens/shipment_input_screen.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/models/route_segment.dart';
import 'package:logistics_supply_app/services/auth_service.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/services/geo_coding_services.dart';
import 'package:logistics_supply_app/utils/indian_metro_sectors.dart';
import 'package:logistics_supply_app/widgets/location_selector_widget.dart';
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
  String _shipmentScope = 'Global';

  bool _isLoading = false;

  static const List<String> _transportModes = ['Road', 'Flight', 'Train', 'Seaway'];
  static const Map<String, IconData> _transportModeIcons = {
    'Road': Icons.local_shipping,
    'Flight': Icons.flight,
    'Train': Icons.train,
    'Seaway': Icons.directions_boat,
  };
  
  static const List<String> _routePreferences = ['Shortest Path', 'Safest Path'];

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

  Future<void> _showSuccessDialog(String message) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.white.withValues(alpha: 0.9),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 60),
                const SizedBox(height: 16),
                const Text(
                  'Success!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  child: const Text(
                    'OK',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showErrorDialog(String message) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.white.withValues(alpha: 0.9),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.red, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error, color: Colors.red, size: 60),
                const SizedBox(height: 16),
                const Text(
                  'Error!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  child: const Text(
                    'OK',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /* ---------- segment helpers ---------- */

  void _addSegment() {
    setState(() {
      final newSegment = _SegmentData();
      if (_routeSegmentsData.isNotEmpty) {
        final previousSegment = _routeSegmentsData.last;
        // Copy destination from previous segment to origin of new segment
        newSegment.setOrigin(
          previousSegment.destinationCity ?? previousSegment.destinationController.text,
          previousSegment.destinationSector,
          previousSegment.destinationLandmark,
        );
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
      final previousSegment = _routeSegmentsData[i - 1];
      _routeSegmentsData[i].setOrigin(
        previousSegment.destinationCity ?? previousSegment.destinationController.text,
        previousSegment.destinationSector,
        previousSegment.destinationLandmark,
      );
    }
    
    // Force rebuild to update LocationSelectorWidgets
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          // This triggers a rebuild with updated values
        });
      }
    });
  }

  void _onDestinationChanged(int segmentIndex, String city, String? sector, String? landmark) {
    setState(() {
      _routeSegmentsData[segmentIndex].setDestination(city, sector, landmark);
      
      // Update all subsequent segments' origins
      for (int i = segmentIndex + 1; i < _routeSegmentsData.length; i++) {
        _routeSegmentsData[i].setOrigin(city, sector, landmark);
      }
    });
    
    // Force rebuild of subsequent segments by using a post-frame callback
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          // This triggers a rebuild with updated keys and values
        });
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
      if (mounted) await _showErrorDialog('Google Geocoding API key is missing. Please check your .env file.');
      return;
    }

    final volume = double.tryParse(_shipmentVolumeController.text);
    if (volume == null || volume <= 0) {
      if (mounted) await _showErrorDialog('Please enter a valid positive volume.');
      return;
    }

    if (_routeSegmentsData.isEmpty) {
      if (mounted) await _showErrorDialog('Please add at least one route segment.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final uid = _authService.getCurrentUserId();
      if (uid == null) {
        if (mounted) await _showErrorDialog('User not logged in.');
        return;
      }

      final geo = GeocodingService(_googleGeocodingApiKey);
      final segments = <RouteSegment>[];

      String qualifyAddress(String name) {
        final trimmed = name.trim();
        if (_shipmentScope == 'India Metros') {
          // For India metros, the address is already formatted with sector info
          return trimmed.contains(', India') ? trimmed : '$trimmed, India';
        }
        return trimmed;
      }

      final allPlaces = <String>{};
      for (final seg in _routeSegmentsData) {
        // Use the formatted addresses from segment data
        allPlaces.add(qualifyAddress(seg.getOriginAddress()));
        allPlaces.add(qualifyAddress(seg.getDestinationAddress()));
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
        final startLocation = seg.getOriginAddress();
        final endLocation = seg.getDestinationAddress();
        final mode = seg.modeOfTransport!;

        final startCoords = geocodedData[qualifyAddress(startLocation)];
        final endCoords = geocodedData[qualifyAddress(endLocation)];

        if (startCoords == null || endCoords == null) {
          throw Exception('Missing geocoded data for one or more locations.');
        }

        final distance = _calculateDistance(
          startCoords['latitude']!,
          startCoords['longitude']!,
          endCoords['latitude']!,
          endCoords['longitude']!,
        );

        final newSegment = RouteSegment(
          startCountryName: seg.originController.text,
          endCountryName: seg.destinationController.text,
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

      final originLocation = _routeSegmentsData.first.getOriginAddress();
      final destinationLocation = _routeSegmentsData.last.getDestinationAddress();
      
      final shipmentOrigin = geocodedData[qualifyAddress(originLocation)];
      final shipmentDestination = geocodedData[qualifyAddress(destinationLocation)];
      
      if (shipmentOrigin == null || shipmentDestination == null) {
        throw Exception('Failed to get coordinates for the shipment origin or destination.');
      }
      
      final shipment = Shipment(
        userId: uid,
        originCountryName: _routeSegmentsData.first.originController.text,
        origin: shipmentOrigin,
        destinationCountryName: _routeSegmentsData.last.destinationController.text,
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

      await _dataService.addShipment(shipment);
      if (mounted) await _showSuccessDialog('Shipment created successfully!');
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) await _showErrorDialog('Failed to create shipment: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /* ---------- UI helpers ---------- */

  Widget _buildModeDropdown(_SegmentData seg) {
    return DropdownButtonFormField<String>(
      value: seg.modeOfTransport,
      decoration: const InputDecoration(
        labelText: 'Mode of Transport',
        hintText: 'Select transport mode',
        border: OutlineInputBorder(),
        prefixIcon: null, // Removed prefix icon to avoid redundancy
      ),
      items: _transportModes.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
      onChanged: (v) => setState(() => seg.modeOfTransport = v),
      validator: (v) => v == null ? 'Required' : null,
    );
  }

  Widget _buildSegmentCard(_SegmentData seg, int index) {
    return Card(
      // CRITICAL: Add stable key for each segment card
      key: ValueKey('segment_card_$index'),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Segment ${index + 1}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                if (_routeSegmentsData.length > 1)
                  Tooltip(
                    message: 'Remove this segment',
                    child: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _removeSegment(index),
                    ),
                  ),
              ],
            ),
            const Divider(),
            
            // Origin Location Selector
            LocationSelectorWidget(
              key: ValueKey('origin_${_shipmentScope}_$index'),
              initialCity: seg.originCity,
              initialSector: seg.originSector,
              initialLandmark: seg.originLandmark,
              isIndiaMetros: _shipmentScope == 'India Metros',
              onLocationSelected: (city, sector, landmark) {
                setState(() {
                  seg.setOrigin(city, sector, landmark);
                });
                if (index == 0) {
                  // If this is the first segment, update all subsequent origins
                  _updateSegmentChain();
                }
              },
              label: 'Origin Country',
              hintText: 'Enter origin location',
              enabled: index == 0, // Only first segment can change origin
            ),
            
            const SizedBox(height: 12),
            
            // Destination Location Selector
            LocationSelectorWidget(
              key: ValueKey('destination_${_shipmentScope}_$index'),
              initialCity: seg.destinationCity,
              initialSector: seg.destinationSector,
              initialLandmark: seg.destinationLandmark,
              isIndiaMetros: _shipmentScope == 'India Metros',
              onLocationSelected: (city, sector, landmark) {
                setState(() {
                  seg.setDestination(city, sector, landmark);
                });
                _onDestinationChanged(index, city, sector, landmark);
              },
              label: 'Destination Country',
              hintText: 'Enter destination location',
              enabled: true,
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
                      decoration: const InputDecoration(
                        labelText: 'Shipment Scope',
                        hintText: 'Select shipment scope',
                        prefixIcon: const Icon(Icons.public),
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
                        hintText: 'Enter volume in cubic meters',
                        prefixIcon: const Icon(Icons.square_foot),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedRoutePreference,
                      decoration: const InputDecoration(
                        labelText: 'Route Preference',
                        hintText: 'Select route preference',
                        prefixIcon: const Icon(Icons.alt_route),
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
                    Tooltip(
                      message: 'Add another segment to your route',
                      child: ElevatedButton.icon(
                        onPressed: _addSegment,
                        icon: const Icon(Icons.add),
                        label: const Text('Add Segment'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: Tooltip(
                        message: 'Submit your shipment request',
                        child: ElevatedButton(
                          onPressed: _submitShipmentRequest,
                          child: const Text('Create Shipment'),
                        ),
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
  
  // New fields for hierarchical location support with landmarks
  String? originCity;
  String? originSector;
  String? originLandmark;
  String? destinationCity;
  String? destinationSector;
  String? destinationLandmark;
  
  // Helper methods to get formatted addresses
  String getOriginAddress() {
    if (originCity == null) return originController.text;
    return IndianMetroSectors.getFormattedAddress(originCity!, originSector);
  }
  
  String getDestinationAddress() {
    if (destinationCity == null) return destinationController.text;
    return IndianMetroSectors.getFormattedAddress(destinationCity!, destinationSector);
  }
  
  // Set origin with city, sector, and landmark
  void setOrigin(String city, String? sector, String? landmark) {
    originCity = city;
    originSector = sector;
    originLandmark = landmark;
    originController.text = _formatLocationText(city, sector, landmark);
  }
  
  // Set destination with city, sector, and landmark
  void setDestination(String city, String? sector, String? landmark) {
    destinationCity = city;
    destinationSector = sector;
    destinationLandmark = landmark;
    destinationController.text = _formatLocationText(city, sector, landmark);
  }
  
  // Helper method to format location text consistently
  String _formatLocationText(String city, String? sector, String? landmark) {
    if (landmark != null && sector != null) {
      return '$landmark, $sector, $city';
    } else if (sector != null) {
      return '$sector, $city';
    } else {
      return city;
    }
  }
}