import 'package:flutter/material.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/services/auth_service.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/services/geo_coding_services.dart';
import 'dart:math';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:logistics_supply_app/models/route_segment.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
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

  @override
  void initState() {
    super.initState();
    _dataService = DataService(appId: DefaultFirebaseOptions.currentPlatform.appId);
    _geocodingService = GeocodingService(_googleGeocodingApiKey);

    _addSegment();
    _addSegment();
  }
  
  bool _isLoading = false;

  static const List<String> _countrySuggestions = [
    'United States', 'Canada', 'Mexico', 'Brazil', 'Argentina', 'United Kingdom', 'France',
    'Germany', 'Italy', 'Spain', 'Netherlands', 'Sweden', 'Norway', 'China', 'India',
    'Japan', 'Australia', 'New Zealand', 'South Africa', 'Nigeria', 'Egypt',
    'United Arab Emirates', 'Saudi Arabia', 'Singapore', 'Malaysia', 'Indonesia',
    'Thailand', 'Vietnam', 'Philippines', 'South Korea', 'Russia', 'Turkey', 'Israel',
    'Colombia', 'Peru', 'Chile', 'Pakistan', 'Bangladesh', 'Iran', 'Ukraine', 'Poland',
    'Belgium', 'Switzerland', 'Austria', 'Portugal', 'Greece', 'Ireland', 'Denmark',
    'Finland', 'Czech Republic', 'Hungary', 'Romania', 'Croatia', 'Serbia', 'Bulgaria',
    'Kenya', 'Ghana', 'Algeria', 'Morocco', 'Tunisia', 'Ethiopia',
    'Democratic Republic of the Congo', 'Tanzania', 'Uganda', 'Angola', 'Mozambique',
    'Madagascar', 'Cameroon', 'Côte d\'Ivoire', 'Niger', 'Burkina Faso', 'Mali', 'Senegal',
    'Guinea', 'Rwanda', 'Somalia', 'Chad', 'Zimbabwe', 'Zambia', 'Dominican Republic',
    'Cuba', 'Haiti', 'Guatemala', 'Honduras', 'El Salvador', 'Nicaragua', 'Costa Rica',
    'Panama', 'Venezuela', 'Ecuador', 'Bolivia', 'Paraguay', 'Uruguay', 'Kazakhstan',
    'Uzbekistan', 'Afghanistan', 'Syria', 'Iraq', 'Yemen', 'Oman', 'Qatar', 'Bahrain',
    'Kuwait', 'Lebanon', 'Jordan', 'Palestine', 'Sri Lanka', 'Nepal', 'Myanmar',
    'Cambodia', 'Laos', 'Mongolia', 'North Korea', 'Fiji', 'Papua New Guinea',
    'Solomon Islands', 'Vanuatu', 'New Caledonia', 'French Polynesia',
  ];

  static const List<String> _transportModes = [
    'Road',
    'Flight',
    'Train',
    'Seaway',
  ];

  static const Map<String, IconData> _transportModeIcons = {
    'Road': Icons.local_shipping,
    'Flight': Icons.flight,
    'Train': Icons.train,
    'Seaway': Icons.directions_boat,
  };

  @override
  void dispose() {
    _shipmentVolumeController.dispose();
    for (var segment in _routeSegmentsData) {
      segment.originController.dispose();
      segment.destinationController.dispose();
    }
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }
  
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

  void _addSegment() {
    setState(() {
      _routeSegmentsData.add(_SegmentData());
      if (_routeSegmentsData.length > 1) {
        // Link the origin of the new segment to the destination of the previous one
        final previousSegment = _routeSegmentsData[_routeSegmentsData.length - 2];
        final newSegment = _routeSegmentsData.last;
        newSegment.originController.text = previousSegment.destinationController.text;
      }
    });
  }

  void _removeSegment(int index) {
    if (index >= 0 && index < _routeSegmentsData.length) {
      setState(() {
        final removedSegment = _routeSegmentsData.removeAt(index);
        removedSegment.originController.dispose();
        removedSegment.destinationController.dispose();

        // If a segment is removed, update the link for the subsequent segment
        if (index < _routeSegmentsData.length && index > 0) {
          final previousSegment = _routeSegmentsData[index - 1];
          final currentSegment = _routeSegmentsData[index];
          currentSegment.originController.text = previousSegment.destinationController.text;
        }
      });
    }
  }

  Future<void> _submitShipmentRequest() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      if (_routeSegmentsData.isEmpty) {
        _showMessage('Please add at least one route segment.', isError: true);
        return;
      }
      
      final volume = double.tryParse(_shipmentVolumeController.text);
      if (volume == null || volume <= 0) {
        _showMessage('Please enter a valid positive number for volume.', isError: true);
        return;
      }

      setState(() {
        _isLoading = true;
      });

      try {
        final userId = _authService.getCurrentUserId();
        if (userId == null) {
          _showMessage('User not logged in. Please sign in.', isError: true);
          return;
        }

        List<RouteSegment> finalSegments = [];
        
        // This is a list of Futures for geocoding all start/end points
        final List<Future<Map<String, dynamic>?>> geocodingFutures = [];
        
        // Geocode all unique start and end points first to avoid redundant API calls
        final allCountries = <String>{};
        for (final segmentData in _routeSegmentsData) {
          allCountries.add(segmentData.originController.text.trim());
          allCountries.add(segmentData.destinationController.text.trim());
        }
        
        final Map<String, Map<String, dynamic>?> geocodedData = {};
        for (final country in allCountries) {
          geocodedData[country] = await _geocodingService.getCoordinatesForAddress(country);
        }
        
        // Now build the list of RouteSegments using the geocoded data
        for (var i = 0; i < _routeSegmentsData.length; i++) {
          final segmentData = _routeSegmentsData[i];
          final currentOriginName = segmentData.originController.text.trim();
          final currentDestinationName = segmentData.destinationController.text.trim();
          final mode = segmentData.modeOfTransport;
          
          if (mode == null) {
            _showMessage('Please select a mode of transport for all segments.', isError: true);
            setState(() { _isLoading = false; });
            return;
          }

          final originCoords = geocodedData[currentOriginName];
          final destinationCoords = geocodedData[currentDestinationName];
          
          if (originCoords == null || destinationCoords == null) {
            _showMessage('Could not get coordinates for all segments. Please check country names.', isError: true);
            setState(() { _isLoading = false; });
            return;
          }

          final distance = _calculateDistance(
            originCoords['latitude']!, originCoords['longitude']!,
            destinationCoords['latitude']!, destinationCoords['longitude']!,
          );

          finalSegments.add(RouteSegment(
            providerName: 'Simulated Provider',
            providerId: 'sim_001',
            routeDescription: 'straight_line_polyline',
            estimatedCost: distance * 0.001,
            estimatedTurns: 0,
            estimatedDeliveryTime: DateTime.now().add(Duration(days: (distance / 1000).round())),
            modeOfTransport: mode,
            startLocation: originCoords,
            endLocation: destinationCoords,
            distance: distance,
          ));
        }

        final newShipment = Shipment(
          userId: userId,
          originCountryName: _routeSegmentsData.first.originController.text.trim(),
          origin: geocodedData[_routeSegmentsData.first.originController.text.trim()]!,
          destinationCountryName: _routeSegmentsData.last.destinationController.text.trim(),
          destination: geocodedData[_routeSegmentsData.last.destinationController.text.trim()]!,
          volumeCubicMeters: volume,
          createdAt: DateTime.now(),
          status: 'pending_options',
          routeSegments: finalSegments,
        );
        
        await _dataService.addShipment(newShipment);
        _showMessage('Shipment request submitted successfully!');
        Navigator.of(context).pop();

      } catch (e) {
        _showMessage('Failed to submit shipment: $e', isError: true);
        debugPrint('ERROR: Failed to submit shipment: $e');
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Shipment Request'),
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
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Card(
              elevation: 10,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              margin: const EdgeInsets.symmetric(horizontal: 20),
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.add_road,
                        size: 90,
                        color: Theme.of(context).primaryColor,
                      ),
                      const SizedBox(height: 15),
                      Text(
                        'Enter Shipment Details',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Fill in the details to find the best route options for your cargo.',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: Colors.grey.shade600,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 30),
                      
                      TextFormField(
                        controller: _shipmentVolumeController,
                        decoration: InputDecoration(
                          labelText: 'Volume (Cubic Meters)',
                          hintText: 'e.g., 10.5',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          prefixIcon: const Icon(Icons.square_foot),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter the volume.';
                          }
                          if (double.tryParse(value) == null || double.parse(value) <= 0) {
                            return 'Please enter a valid positive number.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      const Divider(height: 30),
                      Text(
                        'Route Segments',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),

                      ListView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        shrinkWrap: true,
                        itemCount: _routeSegmentsData.length,
                        itemBuilder: (context, index) {
                          final segment = _routeSegmentsData[index];
                          // Link the origin of the current segment to the destination of the previous
                          if (index > 0) {
                            segment.originController.text = _routeSegmentsData[index-1].destinationController.text;
                          }
                          return _buildSegmentCard(segment, index);
                        },
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: _addSegment,
                        icon: const Icon(Icons.add),
                        label: const Text('Add Another Segment'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.secondary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 30),
                      
                      _isLoading
                          ? const CircularProgressIndicator()
                          : SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _submitShipmentRequest,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Theme.of(context).colorScheme.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 18),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 5,
                                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                child: const Text('Find Route Options'),
                              ),
                            ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSegmentCard(_SegmentData segment, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Segment ${index + 1}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                if (_routeSegmentsData.length > 1)
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _removeSegment(index),
                  ),
              ],
            ),
            const Divider(),
            _buildCountryAutocomplete(
              controller: segment.originController,
              labelText: 'Origin (Country)',
              hintText: 'e.g., Germany',
              icon: Icons.location_on,
              isEnabled: index == 0, // Only the first segment's origin can be manually entered
              onCountrySelected: (String countryName) {
                if (index == 0) {
                  // Update the first segment's origin
                  _routeSegmentsData.first.originController.text = countryName;
                }
              }
            ),
            const SizedBox(height: 15),
            _buildCountryAutocomplete(
              controller: segment.destinationController,
              labelText: 'Destination (Country)',
              hintText: 'e.g., France',
              icon: Icons.flag,
              isEnabled: true,
              onCountrySelected: (String countryName) {
                // Update the destination of the current segment
                segment.destinationController.text = countryName;
                // If this isn't the last segment, update the origin of the next one
                if (index < _routeSegmentsData.length - 1) {
                  _routeSegmentsData[index + 1].originController.text = countryName;
                }
              }
            ),
            const SizedBox(height: 15),
            _buildModeDropdown(segment),
          ],
        ),
      ),
    );
  }

  Widget _buildCountryAutocomplete({
    required TextEditingController controller,
    required String labelText,
    required String hintText,
    required IconData icon,
    required bool isEnabled,
    required Function(String) onCountrySelected,
  }) {
    return Autocomplete<String>(
      optionsBuilder: (TextEditingValue textEditingValue) {
        if (textEditingValue.text.isEmpty) {
          return const Iterable<String>.empty();
        }
        return _countrySuggestions.where((String option) {
          return option.toLowerCase().contains(textEditingValue.text.toLowerCase());
        });
      },
      onSelected: (String selection) {
        controller.text = selection;
        onCountrySelected(selection);
      },
      fieldViewBuilder: (BuildContext context,
          TextEditingController textEditingController,
          FocusNode focusNode,
          VoidCallback onFieldSubmitted) {
        return TextFormField(
          enabled: isEnabled,
          controller: textEditingController,
          focusNode: focusNode,
          decoration: InputDecoration(
            labelText: labelText,
            hintText: hintText,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            prefixIcon: Icon(icon),
            filled: true,
            fillColor: isEnabled ? Colors.grey.shade50 : Colors.grey.shade300,
          ),
          textCapitalization: TextCapitalization.words,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter a country.';
            }
            if (!_countrySuggestions.any((country) => country.toLowerCase() == value.toLowerCase())) {
              return 'Please select a valid country.';
            }
            return null;
          },
        );
      },
      optionsViewBuilder: (BuildContext context,
          AutocompleteOnSelected<String> onSelected,
          Iterable<String> options) {
        return Material(
          elevation: 4.0,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: MediaQuery.of(context).size.width * 0.75,
            height: min(200.0, options.length * 48.0),
            child: ListView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              itemCount: options.length,
              itemBuilder: (BuildContext context, int index) {
                final String option = options.elementAt(index);
                return InkWell(
                  onTap: () {
                    onSelected(option);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(option),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildModeDropdown(_SegmentData segment) {
    return DropdownButtonFormField<String>(
      value: segment.modeOfTransport,
      decoration: InputDecoration(
        labelText: 'Mode of Transport',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        prefixIcon: Icon(_transportModeIcons[segment.modeOfTransport]),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
      items: _transportModes.map((String mode) {
        return DropdownMenuItem<String>(
          value: mode,
          child: Text(mode),
        );
      }).toList(),
      onChanged: (String? newValue) {
        setState(() {
          segment.modeOfTransport = newValue;
        });
      },
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please select a mode of transport.';
        }
        return null;
      },
    );
  }
}

class _SegmentData {
  String? modeOfTransport = 'Road';
  final TextEditingController originController = TextEditingController();
  final TextEditingController destinationController = TextEditingController();
}
