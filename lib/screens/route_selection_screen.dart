import 'package:flutter/material.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/services/notification_service.dart';
import 'package:logistics_supply_app/services/auth_service.dart';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'dart:math';
import 'package:logistics_supply_app/models/route_segment.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:logistics_supply_app/utils/currency_formatter.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:logistics_supply_app/services/google_maps_service.dart';

class RouteSelectionScreen extends StatefulWidget {
  final Shipment shipment;

  const RouteSelectionScreen({super.key, required this.shipment});

  @override
  State<RouteSelectionScreen> createState() => _RouteSelectionScreenState();
}

class _RouteSelectionScreenState extends State<RouteSelectionScreen> {
  late final DataService _dataService;
  final NotificationService _notificationService = NotificationService();
  final AuthService _authService = AuthService();
  late Shipment _currentShipment;
  String _selectedRoutePreference = 'Shortest Path';
  String? _lastDrawnShipmentId;
  String? _lastDrawnRoutePreference;

  GoogleMapController? mapController;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};

  bool _isMapReady = false;
  bool _isDrawingRoute = false;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _dataService = DataService(appId: DefaultFirebaseOptions.currentPlatform.appId);
    _currentShipment = widget.shipment;
    _selectedRoutePreference = widget.shipment.routePreference ?? 'Shortest Path';
  }

  @override
  void dispose() {
    mapController?.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _updateRoutePreference(String newPreference) async {
    if (_selectedRoutePreference == newPreference || _isDrawingRoute) return;
    
    debugPrint('Updating route preference from $_selectedRoutePreference to $newPreference');
    
    // CRITICAL FIX: Update state and trigger UI rebuild for route switching
    setState(() {
      _selectedRoutePreference = newPreference;
    });
    
    _lastDrawnRoutePreference = null; // Reset to allow redraw
    
    // Trigger immediate redraw
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted && _isMapReady && !_isDrawingRoute) {
        _drawRouteOnMap();
      }
    });
  }

  Future<void> _selectRoute() async {
    if (_currentShipment.id == null) {
      _showMessage('Cannot book shipment: Shipment ID is missing.', isError: true);
      return;
    }
    if (_currentShipment.status == 'booked') {
      _showMessage('This shipment is already booked!', isError: true);
      return;
    }
    
    final selectedSegments = _selectedRoutePreference == 'Safest Path' 
        ? _currentShipment.availableRoutes!.safestPath
        : _currentShipment.availableRoutes!.shortestPath;

    double totalCost = selectedSegments.fold(0.0, (sum, segment) => sum + segment.estimatedCost);

    final bool? confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Route & Price'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selected Preference: ${_currentShipment.routePreference ?? 'Shortest Path'}',
                  style: Theme.of(dialogContext).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                const Text('Pricing Breakdown:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...selectedSegments.asMap().entries.map((entry) {
                  final index = entry.key;
                  final segment = entry.value;
                  return _buildSegmentPriceCard(
                    segment, 
                    index, 
                    Theme.of(dialogContext).colorScheme.secondary,
                    key: ValueKey('segment_price_$index'),
                  );
                }).toList(),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total Cost:', style: Theme.of(dialogContext).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    Text(
                      CurrencyFormatter.formatCost(totalCost, _currentShipment.shipmentScope),
                      style: Theme.of(dialogContext).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(dialogContext).primaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Are you sure you want to book this shipment?'),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      final updatedShipment = _currentShipment.copyWith(
        status: 'booked',
        updatedAt: DateTime.now(),
        routePreference: _selectedRoutePreference,
      );
      try {
        await _dataService.updateShipment(updatedShipment);
        
        // Create booking notification
        final userId = _authService.getCurrentUserId();
        if (userId != null && _currentShipment.id != null) {
          await _notificationService.createBookingNotification(
            userId: userId,
            shipmentId: _currentShipment.id!,
            origin: _currentShipment.originCountryName,
            destination: _currentShipment.destinationCountryName,
          );
        }
        
        _showMessage('Shipment booked successfully!');
        if (mounted) Navigator.of(context).pop();
      } catch (e) {
        debugPrint('Error booking shipment: $e');
        _showMessage('Failed to book shipment: $e', isError: true);
      }
    }
  }

  Future<void> _cancelShipment() async {
    if (_currentShipment.id == null) {
      _showMessage('Cannot cancel shipment: Shipment ID is missing.', isError: true);
      return;
    }

    // Check if within 2-hour cancellation window
    if (_currentShipment.updatedAt == null) {
      _showMessage('Cannot determine booking time. Please contact support.', isError: true);
      return;
    }

    final hoursSinceBooking = DateTime.now().difference(_currentShipment.updatedAt!).inHours;
    if (hoursSinceBooking >= 2) {
      _showMessage('Cancellation period has expired. You can only cancel within 2 hours of booking.', isError: true);
      return;
    }

    final minutesRemaining = 120 - DateTime.now().difference(_currentShipment.updatedAt!).inMinutes;

    final bool? confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Cancellation'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Are you sure you want to cancel this shipment?'),
              const SizedBox(height: 12),
              Text(
                'Time remaining for cancellation: $minutesRemaining minutes',
                style: TextStyle(
                  fontSize: 12,
                  color: minutesRemaining < 30 ? Colors.red : Colors.orange,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'This action cannot be undone.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('No, Keep It'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Yes, Cancel', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      try {
        final updatedShipment = _currentShipment.copyWith(
          status: 'cancelled',
          updatedAt: DateTime.now(),
        );
        await _dataService.updateShipment(updatedShipment);
        
        // Create cancellation notification
        final userId = _authService.getCurrentUserId();
        if (userId != null && _currentShipment.id != null) {
          await _notificationService.createCancellationNotification(
            userId: userId,
            shipmentId: _currentShipment.id!,
            origin: _currentShipment.originCountryName,
            destination: _currentShipment.destinationCountryName,
          );
        }
        
        _showMessage('Shipment cancelled successfully!');
        if (mounted) Navigator.of(context).pop();
      } catch (e) {
        debugPrint('Error cancelling shipment: $e');
        _showMessage('Failed to cancel shipment: $e', isError: true);
      }
    }
  }
  
  void _onMapCreated(GoogleMapController controller) {
    debugPrint('Google Map created');
    mapController = controller;
    // CRITICAL: Avoid setState in map creation - use non-rebuilding state update
    _isMapReady = true;

    // Set initial camera position to show India center instead of (0,0)
    controller.animateCamera(
      CameraUpdate.newCameraPosition(
        const CameraPosition(
          target: LatLng(20.5937, 78.9629), // Center of India
          zoom: 5.0,
        ),
      ),
    );

    // Draw route immediately after map is created
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted && _isMapReady) {
        _drawRouteOnMap();
      }
    });
  }

  void _drawRouteOnMap() {
    // Simplified guard conditions - remove complex state checks
    if (!_isMapReady || 
        mapController == null || 
        _isDrawingRoute ||
        !mounted) {
      debugPrint('Skipping route draw - basic conditions not met');
      return;
    }
    
    // Check for route data availability
    final segmentsToDraw = _selectedRoutePreference == 'Safest Path'
        ? _currentShipment.availableRoutes?.safestPath
        : _currentShipment.availableRoutes?.shortestPath;

    if (segmentsToDraw == null || segmentsToDraw.isEmpty) {
      debugPrint('No route segments available for selected preference');
      return;
    }

    // Skip if already drawn for current preference
    if (_lastDrawnShipmentId == _currentShipment.id && 
        _lastDrawnRoutePreference == _selectedRoutePreference) {
      debugPrint('Route already drawn for current preference');
      return;
    }

    debugPrint('Drawing route with ${segmentsToDraw.length} segments for $_selectedRoutePreference');
    
    // Set drawing state
    _isDrawingRoute = true;

    try {
      _createMarkersAndPolylines(segmentsToDraw);
      _adjustCameraToFitRoute(segmentsToDraw);

      // Mark this route as drawn
      _lastDrawnShipmentId = _currentShipment.id;
      _lastDrawnRoutePreference = _selectedRoutePreference;
      
    } catch (e) {
      debugPrint('Error drawing route: $e');
    } finally {
      // Reset drawing state without setState
      _isDrawingRoute = false;
    }
  }

  void _createMarkersAndPolylines(List<RouteSegment> segments) {
    final newMarkers = <Marker>{};
    final newPolylines = <Polyline>{};
    final allPoints = <LatLng>[];

    for (int i = 0; i < segments.length; i++) {
      final segment = segments[i];
      
      if (i == 0) {
        final startLat = segment.startLocation['latitude'] as double?;
        final startLng = segment.startLocation['longitude'] as double?;
        
        if (startLat != null && startLng != null) {
          final startPoint = LatLng(startLat, startLng);
          allPoints.add(startPoint);
          
          newMarkers.add(
            Marker(
              markerId: const MarkerId('origin'),
              position: startPoint,
              infoWindow: InfoWindow(
                title: 'Origin', 
                snippet: segment.startCity != null && segment.startSector != null
                    ? '${segment.startSector}, ${segment.startCity}'
                    : segment.startCity ?? segment.startCountryName
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
            ),
          );
        }
      }
      
      final endLat = segment.endLocation['latitude'] as double?;
      final endLng = segment.endLocation['longitude'] as double?;
      
      if (endLat != null && endLng != null) {
        final endPoint = LatLng(endLat, endLng);
        allPoints.add(endPoint);
        
        if (i == segments.length - 1) {
          newMarkers.add(
            Marker(
              markerId: const MarkerId('destination'),
              position: endPoint,
              infoWindow: InfoWindow(
                title: 'Destination', 
                snippet: segment.endCity != null && segment.endSector != null
                    ? '${segment.endSector}, ${segment.endCity}'
                    : segment.endCity ?? segment.endCountryName
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
            ),
          );
        } else {
          newMarkers.add(
            Marker(
              markerId: MarkerId('waypoint_$i'),
              position: endPoint,
              infoWindow: InfoWindow(
                title: 'Waypoint', 
                snippet: segment.endCity != null && segment.endSector != null
                    ? '${segment.endSector}, ${segment.endCity}'
                    : segment.endCity ?? segment.endCountryName
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
            ),
          );
        }
      }
      
      final segmentPoints = _getSegmentPoints(segment);
      if (segmentPoints.isNotEmpty) {
        allPoints.addAll(segmentPoints);
        
        newPolylines.add(
          Polyline(
            polylineId: PolylineId('segment_$i'),
            points: segmentPoints,
            color: _getColorForTransportMode(segment.modeOfTransport),
            width: 4,
          ),
        );
      }
    }

    debugPrint('Created ${newMarkers.length} markers and ${newPolylines.length} polylines');
    debugPrint('Total points: ${allPoints.length}');

    // CRITICAL FIX: Update markers and polylines directly without setState
    _markers = newMarkers;
    _polylines = newPolylines;
  }

  List<LatLng> _getSegmentPoints(RouteSegment segment) {
    final points = <LatLng>[];
    
    final startLat = segment.startLocation['latitude'] as double?;
    final startLng = segment.startLocation['longitude'] as double?;
    final endLat = segment.endLocation['latitude'] as double?;
    final endLng = segment.endLocation['longitude'] as double?;
    
    if (startLat == null || startLng == null || endLat == null || endLng == null) {
      debugPrint('Missing coordinates for segment: ${segment.startCountryName} -> ${segment.endCountryName}');
      return points;
    }
    
    if (segment.routeDescription == 'straight_line_polyline' || segment.routeDescription.isEmpty) {
      points.add(LatLng(startLat, startLng));
      points.add(LatLng(endLat, endLng));
      debugPrint('Added straight line for ${segment.startCountryName} -> ${segment.endCountryName}');
    } else {
      try {
        final String googleMapsApiKey = dotenv.env['GOOGLE_GEOCODING_API_KEY'] ?? '';
        PolylinePoints polylinePoints = PolylinePoints(apiKey: googleMapsApiKey);
        List<PointLatLng> decodedPoints = PolylinePoints.decodePolyline(segment.routeDescription);
        
        for (var point in decodedPoints) {
          points.add(LatLng(point.latitude, point.longitude));
        }
        debugPrint('Decoded ${decodedPoints.length} points for ${segment.startCountryName} -> ${segment.endCountryName}');
      } catch (e) {
        debugPrint('Failed to decode polyline, using straight line: $e');
        points.add(LatLng(startLat, startLng));
        points.add(LatLng(endLat, endLng));
      }
    }
    
    return points;
  }

  Color _getColorForTransportMode(String mode) {
    switch (mode.toLowerCase()) {
      case 'flight':
        return Colors.blue;
      case 'road':
        return Colors.green;
      case 'train':
        return Colors.orange;
      case 'seaway':
        return Colors.purple;
      default:
        return Colors.blue;
    }
  }

  void _adjustCameraToFitRoute(List<RouteSegment> segments) {
    if (mapController == null || segments.isEmpty || !mounted) {
      return;
    }

    final positions = <LatLng>[];
    for (final seg in segments) {
      final start = seg.startLocation;
      final end = seg.endLocation;
      if (start.isNotEmpty && start['latitude'] != null && start['longitude'] != null) {
        positions.add(LatLng(start['latitude']!, start['longitude']!));
      }
      if (end.isNotEmpty && end['latitude'] != null && end['longitude'] != null) {
        positions.add(LatLng(end['latitude']!, end['longitude']!));
      }
    }
    
    if (positions.isEmpty) {
      debugPrint('No coordinates to adjust camera to.');
      return;
    }

    double minLat = positions.map((p) => p.latitude).reduce(min);
    double maxLat = positions.map((p) => p.latitude).reduce(max);
    double minLng = positions.map((p) => p.longitude).reduce(min);
    double maxLng = positions.map((p) => p.longitude).reduce(max);

    double latPadding = (maxLat - minLat) * 0.2;
    double lngPadding = (maxLng - minLng) * 0.2;

    final bounds = LatLngBounds(
      southwest: LatLng(minLat - latPadding, minLng - lngPadding),
      northeast: LatLng(maxLat + latPadding, maxLng + lngPadding),
    );

    // Delayed camera update without complex state checks
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mapController != null && mounted && !_isDrawingRoute) {
        try {
          mapController!.animateCamera(
            CameraUpdate.newLatLngBounds(bounds, 80.0),
          );
          debugPrint('Camera adjusted to fit route bounds');
        } catch (e) {
          debugPrint('Error with bounds camera update: $e');
          // Fallback to center point if bounds fail
          try {
            final center = LatLng(
              (minLat + maxLat) / 2,
              (minLng + maxLng) / 2,
            );
            mapController!.animateCamera(
              CameraUpdate.newLatLngZoom(center, 8.0),
            );
            debugPrint('Fallback camera update applied');
          } catch (fallbackError) {
            debugPrint('Fallback camera update also failed: $fallbackError');
          }
        }
      }
    });
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitHours = twoDigits(duration.inHours.remainder(24));
    if (duration.inDays > 0) {
      return "${duration.inDays}d ${twoDigitHours}h ${twoDigitMinutes}m";
    } else if (duration.inHours > 0) {
      return "${twoDigitHours}h ${twoDigitMinutes}m";
    } else {
      return "${twoDigits(duration.inSeconds)}s";
    }
  }

  String _formatDistance(double distance) {
    if (distance >= 1000) {
      return '${(distance / 1000).toStringAsFixed(1)} km';
    }
    return '${distance.toStringAsFixed(0)} m';
  }

  Widget _buildGoogleMapWidget() {
    try {
      // Get platform-specific configuration
      final mapConfig = GoogleMapsService.getMapConfiguration();
      
      return GoogleMap(
        key: const ValueKey('route_selection_map'),
        initialCameraPosition: const CameraPosition(
          target: LatLng(20.5937, 78.9629), // Center of India
          zoom: 5.0,
        ),
        onMapCreated: _onMapCreated,
        markers: _markers,
        polylines: _polylines,
        myLocationButtonEnabled: mapConfig['myLocationButtonEnabled'] as bool,
        zoomControlsEnabled: mapConfig['zoomControlsEnabled'] as bool,
        mapType: mapConfig['mapType'] as MapType,
        compassEnabled: mapConfig['compassEnabled'] as bool,
        rotateGesturesEnabled: mapConfig['rotateGesturesEnabled'] as bool,
        scrollGesturesEnabled: mapConfig['scrollGesturesEnabled'] as bool,
        tiltGesturesEnabled: mapConfig['tiltGesturesEnabled'] as bool,
        zoomGesturesEnabled: mapConfig['zoomGesturesEnabled'] as bool,
        onTap: (LatLng position) {
          debugPrint('Map tapped at: ${position.latitude}, ${position.longitude}');
        },
      );
    } catch (e) {
      // Handle Google Maps initialization errors
      debugPrint('Error initializing Google Maps: $e');
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.map_outlined,
              size: 48,
              color: Colors.grey.shade600,
            ),
            const SizedBox(height: 16),
            const Text(
              'Map not available',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please check your internet connection and API configuration',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                // Try to reload the map
                setState(() {
                  // This will trigger a rebuild
                });
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildInfoRow(BuildContext context, IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon, 
            size: 22, // Slightly larger for better visibility
            color: Theme.of(context).colorScheme.primary, // Use primary color scheme
            shadows: const [
              Shadow(
                offset: Offset(1.0, 1.0),
                blurRadius: 2.0,
                color: Colors.black26,
              ),
            ],
          ),
          const SizedBox(width: 8),
          // CRITICAL: Wrap title in Flexible to prevent overflow
          Flexible(
            flex: 2,
            child: Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w600, // Bolder font weight
                color: Theme.of(context).colorScheme.onSurface, // Better contrast
                fontSize: 14,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700, // Even bolder for values
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurface, // Better contrast
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentPriceCard(RouteSegment segment, int index, Color color, {Key? key}) {
    // Enhanced display with sector information if available
    String startDisplay = segment.startCountryName;
    String endDisplay = segment.endCountryName;
    
    // Use enhanced location data if available
    if (segment.startCity != null) {
      startDisplay = segment.startSector != null 
          ? '${segment.startSector}, ${segment.startCity}' 
          : segment.startCity!;
    }
    if (segment.endCity != null) {
      endDisplay = segment.endSector != null 
          ? '${segment.endSector}, ${segment.endCity}' 
          : segment.endCity!;
    }
    
    return Card(
      key: key,
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Segment ${index + 1}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'From: $startDisplay',
                        style: const TextStyle(fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'To: $endDisplay',
                        style: const TextStyle(fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Mode: ${segment.modeOfTransport}',
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                Text(
                  CurrencyFormatter.formatCost(segment.estimatedCost, _currentShipment.shipmentScope),
                  style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 16),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteOptionCard({
    Key? key,
    required String title,
    required List<RouteSegment> segments,
    required double totalCost,
    required double totalDistance,
    required Duration totalDuration,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      key: key,
      onTap: onTap,
      child: Card(
        elevation: isSelected ? 8 : 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: isSelected ? BorderSide(color: Theme.of(context).primaryColor, width: 2) : BorderSide.none,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // CRITICAL: Wrap title in Expanded to prevent overflow
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16, // Controlled font size
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                  if (isSelected) 
                    Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Icon(
                        Icons.check_circle, 
                        color: Colors.green.shade600,
                        size: 24,
                        shadows: const [
                          Shadow(
                            offset: Offset(1.0, 1.0),
                            blurRadius: 2.0,
                            color: Colors.black26,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const Divider(),
              _buildInfoRow(context, Icons.map, 'Distance:', _formatDistance(totalDistance)),
              _buildInfoRow(context, Icons.timer, 'Duration:', _formatDuration(totalDuration)),
              _buildInfoRow(context, Icons.price_change, 'Cost:', CurrencyFormatter.formatCost(totalCost, _currentShipment.shipmentScope)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shipment Details & Route'),
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _dataService.getShipmentStreamWithUserId(widget.shipment.userId, widget.shipment.id!),
        builder: (context, snapshot) {
          // CRITICAL FIX: Provide stable keys and avoid conditional null widgets
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              key: ValueKey('loading_indicator'),
              child: CircularProgressIndicator(),
            );
          }
          if (snapshot.hasError) {
            return Center(
              key: ValueKey('error_display'),
              child: Text('Error: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              key: ValueKey('not_found'),
              child: Text('Shipment not found.'),
            );
          }

          // Get the current shipment from stream for rendering
          final streamShipment = Shipment.fromFirestore(snapshot.data!);
          
          // CRITICAL FIX: Only update internal state on initialization, never in StreamBuilder
          if (!_isInitialized) {
            // Schedule one-time initialization without triggering rebuilds
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && !_isInitialized) {
                _currentShipment = streamShipment;
                _selectedRoutePreference = streamShipment.routePreference ?? 'Shortest Path';
                _isInitialized = true;
                
                // Draw initial route after map is ready
                if (streamShipment.availableRoutes != null) {
                  Future.delayed(const Duration(milliseconds: 1000), () {
                    if (mounted && _isMapReady && !_isDrawingRoute) {
                      _drawRouteOnMap();
                    }
                  });
                }
              }
            });
          }
          
          // Use streamShipment directly for all calculations - NO STATE UPDATES HERE
          final shipmentToRender = streamShipment;
          final shortestPath = shipmentToRender.availableRoutes?.shortestPath ?? [];
          final safestPath = shipmentToRender.availableRoutes?.safestPath ?? [];
          
          final shortestPathCost = shortestPath.fold(0.0, (sum, seg) => sum + seg.estimatedCost);
          final safestPathCost = safestPath.fold(0.0, (sum, seg) => sum + seg.estimatedCost);
          
          final shortestPathDistance = shortestPath.fold(0.0, (sum, seg) => sum + seg.distance);
          final safestPathDistance = safestPath.fold(0.0, (sum, seg) => sum + seg.distance);
          
          final shortestPathDuration = shortestPath.fold(Duration.zero, (sum, seg) => sum + seg.estimatedDeliveryTime.difference(shipmentToRender.createdAt));
          final safestPathDuration = safestPath.fold(Duration.zero, (sum, seg) => sum + seg.estimatedDeliveryTime.difference(shipmentToRender.createdAt));

          final bool isBooked = shipmentToRender.status == 'booked';
          final bool isCancelled = shipmentToRender.status == 'cancelled';
          final bool canSelectRoute = !isBooked && !isCancelled && shortestPath.isNotEmpty;
          
          // Check if shipment can be cancelled (booked within last 2 hours)
          final bool canCancel = isBooked && 
              shipmentToRender.updatedAt != null &&
              DateTime.now().difference(shipmentToRender.updatedAt!).inHours < 2;
          
          // Calculate remaining cancellation time
          final int minutesRemaining = canCancel && shipmentToRender.updatedAt != null
              ? 120 - DateTime.now().difference(shipmentToRender.updatedAt!).inMinutes
              : 0;

          return SingleChildScrollView(
            key: const ValueKey('route_content'),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // CRITICAL: Add stable keys to conditional widgets to prevent flickering
                if (shortestPath.isNotEmpty && safestPath.isNotEmpty) ...[
                  const Text(
                    'Select a Route Option:', 
                    key: ValueKey('route_options_title'),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  // CRITICAL: Fix overflow by making route cards responsive
                  LayoutBuilder(
                    builder: (context, constraints) {
                      // Use Column layout on narrow screens to prevent overflow
                      if (constraints.maxWidth < 600) {
                        return Column(
                          children: [
                            _buildRouteOptionCard(
                              key: const ValueKey('shortest_path_card'),
                              title: 'Shortest Path',
                              segments: shortestPath,
                              totalCost: shortestPathCost,
                              totalDistance: shortestPathDistance,
                              totalDuration: shortestPathDuration,
                              isSelected: _selectedRoutePreference == 'Shortest Path',
                              onTap: () => _updateRoutePreference('Shortest Path'),
                            ),
                            const SizedBox(height: 10),
                            _buildRouteOptionCard(
                              key: const ValueKey('safest_path_card'),
                              title: 'Safest Path',
                              segments: safestPath,
                              totalCost: safestPathCost,
                              totalDistance: safestPathDistance,
                              totalDuration: safestPathDuration,
                              isSelected: _selectedRoutePreference == 'Safest Path',
                              onTap: () => _updateRoutePreference('Safest Path'),
                            ),
                          ],
                        );
                      } else {
                        // Use Row layout on wider screens
                        return Row(
                          key: const ValueKey('route_options_row'),
                          children: [
                            Expanded(
                              child: _buildRouteOptionCard(
                                key: const ValueKey('shortest_path_card'),
                                title: 'Shortest Path',
                                segments: shortestPath,
                                totalCost: shortestPathCost,
                                totalDistance: shortestPathDistance,
                                totalDuration: shortestPathDuration,
                                isSelected: _selectedRoutePreference == 'Shortest Path',
                                onTap: () => _updateRoutePreference('Shortest Path'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _buildRouteOptionCard(
                                key: const ValueKey('safest_path_card'),
                                title: 'Safest Path',
                                segments: safestPath,
                                totalCost: safestPathCost,
                                totalDistance: safestPathDistance,
                                totalDuration: safestPathDuration,
                                isSelected: _selectedRoutePreference == 'Safest Path',
                                onTap: () => _updateRoutePreference('Safest Path'),
                              ),
                            ),
                          ],
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 20),
                ] else if (shortestPath.isEmpty && safestPath.isEmpty) ...[
                  // CRITICAL: Provide feedback when no routes available instead of blank space
                  const Card(
                    key: ValueKey('no_routes_card'),
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline, 
                            color: Colors.orange,
                            size: 24,
                            shadows: [
                              Shadow(
                                offset: Offset(1.0, 1.0),
                                blurRadius: 2.0,
                                color: Colors.black26,
                              ),
                            ],
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Route calculation in progress. Please wait...',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                
                // Shipment Details Card
                Card(
                  key: const ValueKey('shipment_details_card'),
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  margin: const EdgeInsets.only(bottom: 20),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Shipment Details',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const Divider(height: 20),
                        _buildInfoRow(
                          context,
                          Icons.inventory_2,
                          'Volume:',
                          '${shipmentToRender.volumeCubicMeters.toStringAsFixed(2)} m³',
                        ),
                        _buildInfoRow(
                          context,
                          Icons.location_on,
                          'From:',
                          shipmentToRender.originCountryName,
                        ),
                        _buildInfoRow(
                          context,
                          Icons.location_pin,
                          'To:',
                          shipmentToRender.destinationCountryName,
                        ),
                        _buildInfoRow(
                          context,
                          Icons.public,
                          'Scope:',
                          shipmentToRender.shipmentScope,
                        ),
                        _buildInfoRow(
                          context,
                          Icons.info_outline,
                          'Status:',
                          shipmentToRender.status.toUpperCase(),
                        ),
                        if (shipmentToRender.createdAt != null)
                          _buildInfoRow(
                            context,
                            Icons.schedule,
                            'Created:',
                            '${shipmentToRender.createdAt.day}/${shipmentToRender.createdAt.month}/${shipmentToRender.createdAt.year}',
                          ),
                      ],
                    ),
                  ),
                ),
                
                Text(
                  'Route Map View',
                  key: const ValueKey('map_title'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                ),
                const SizedBox(height: 10),
                Container(
                  key: const ValueKey('map_container'),
                  height: 300,
                  width: double.infinity, // Ensure full width
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Theme.of(context).primaryColor, width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: _buildGoogleMapWidget(),
                  ),
                ),
                const SizedBox(height: 20),
                
                Card(
                  key: const ValueKey('shipment_actions_card'),
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  margin: const EdgeInsets.only(bottom: 20),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Shipment Actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        const Divider(height: 20),
                        // CRITICAL: Make buttons responsive to prevent overflow
                        LayoutBuilder(
                          builder: (context, constraints) {
                            if (constraints.maxWidth < 400) {
                              // Stack buttons vertically on very narrow screens
                              return Column(
                                children: [
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: canSelectRoute ? _selectRoute : null,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: canSelectRoute ? Theme.of(context).colorScheme.secondary : Colors.grey,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      child: Text(
                                        isBooked ? 'Route Booked' : 'Select This Route',
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: canCancel ? _cancelShipment : null,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: canCancel ? Colors.red.shade700 : Colors.grey,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      child: Text(
                                        canCancel 
                                            ? 'Cancel Shipment ($minutesRemaining min left)' 
                                            : 'Cannot Cancel (2hr window expired)',
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            } else {
                              // Use row layout on wider screens
                              return Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: canSelectRoute ? _selectRoute : null,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: canSelectRoute ? Theme.of(context).colorScheme.secondary : Colors.grey,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      child: Text(
                                        isBooked ? 'Route Booked' : 'Select This Route',
                                        style: const TextStyle(fontSize: 14),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: canCancel ? _cancelShipment : null,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: canCancel ? Colors.red.shade700 : Colors.grey,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      child: Text(
                                        canCancel 
                                            ? 'Cancel ($minutesRemaining min)' 
                                            : 'Cannot Cancel',
                                        style: const TextStyle(fontSize: 14),
                                        overflow: TextOverflow.ellipsis,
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
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}