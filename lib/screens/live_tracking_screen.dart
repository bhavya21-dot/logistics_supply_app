// lib/screens/live_tracking_screen.dart
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/models/route_segment.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:logistics_supply_app/services/google_maps_service.dart';

class LiveTrackingScreen extends StatefulWidget {
  final Shipment? shipment;

  const LiveTrackingScreen({super.key, this.shipment});

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> {
  late final DataService _dataService;
  
  late Shipment _currentShipment;
  late Stream<Shipment> _shipmentStream;
  
  GoogleMapController? mapController;
  Set<Marker> _markers = <Marker>{};
  Set<Polyline> _polylines = <Polyline>{};
  
  bool _isMapReady = false;
  bool _isDrawingRoute = false;
  Timer? _refreshTimer;
  
  // For simulating live vehicle movement
  int _currentSegmentIndex = 0;
  int _currentPointIndex = 0;
  List<List<LatLng>> _routePoints = [];
  
  // Color scheme matching the app's design
  static const Color primaryDark = Color(0xFF37474F);
  static const Color successGreen = Color(0xFF4CAF50);
  static const Color errorRed = Color(0xFFF44336);
  static const Color infoBlue = Color(0xFF2196F3);
  static const Color warningOrange = Color(0xFFFF9800);

  @override
  void initState() {
    super.initState();
    _dataService = DataService(appId: DefaultFirebaseOptions.currentPlatform.appId);
    
    // Check if we received a shipment through navigation arguments
    if (ModalRoute.of(context)?.settings.arguments is Shipment) {
      _currentShipment = ModalRoute.of(context)!.settings.arguments as Shipment;
    } else if (widget.shipment != null) {
      _currentShipment = widget.shipment!;
    } else {
      // Fallback shipment for demonstration
      _currentShipment = Shipment(
        userId: '',
        originCountryName: 'Unknown Origin',
        origin: {'latitude': 0.0, 'longitude': 0.0},
        destinationCountryName: 'Unknown Destination',
        destination: {'latitude': 0.0, 'longitude': 0.0},
        volumeCubicMeters: 0,
        createdAt: DateTime.now(),
      );
    }
    
    // Set up shipment stream for real-time updates
    if (_currentShipment.id != null) {
      _shipmentStream = _dataService.getShipmentStreamWithUserId(
        _currentShipment.userId, 
        _currentShipment.id!
      ).map((snapshot) => Shipment.fromFirestore(snapshot));
      
      // Set up periodic refresh for simulation (increased to 15 seconds to reduce load)
      _refreshTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
        if (mounted) {
          _updateVehiclePosition();
        }
      });
    }
  }

  @override
  void dispose() {
    mapController?.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _refreshTrackingData() {
    // In a real implementation, this would fetch live tracking data from backend
    // For now, we'll update the vehicle position to simulate live movement
    _updateVehiclePosition();
  }

  void _onMapCreated(GoogleMapController controller) {
    mapController = controller;
    _isMapReady = true;
    
    // Set initial camera position
    controller.animateCamera(
      CameraUpdate.newCameraPosition(
        const CameraPosition(
          target: LatLng(20.5937, 78.9629), // Center of India
          zoom: 5.0,
        ),
      ),
    );
    
    // Draw initial route
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted && _isMapReady) {
        _drawRouteOnMap();
      }
    });
  }

  void _drawRouteOnMap() {
    if (!_isMapReady || mapController == null || _isDrawingRoute) {
      return;
    }
    
    final segments = _currentShipment.routeSegments;
    if (segments.isEmpty) {
      return;
    }
    
    _isDrawingRoute = true;
    
    try {
      _createMarkersAndPolylines(segments);
      _adjustCameraToFitRoute(segments);
    } catch (e) {
      debugPrint('Error drawing route: $e');
      // Show error message to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error loading map. Please check your internet connection and API keys.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _isDrawingRoute = false;
    }
  }

  void _createMarkersAndPolylines(List<RouteSegment> segments) {
    if (_isDrawingRoute) return;
    
    _isDrawingRoute = true;
    
    try {
      final newMarkers = <Marker>{};
      final newPolylines = <Polyline>{};
      
      // Clear route points
      _routePoints.clear();
      
      for (int i = 0; i < segments.length; i++) {
        final segment = segments[i];
        
        // Add origin marker for first segment
        if (i == 0) {
          final startLat = segment.startLocation['latitude'] as double?;
          final startLng = segment.startLocation['longitude'] as double?;
          
          if (startLat != null && startLng != null) {
            final startPoint = LatLng(startLat, startLng);
            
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
        
        // Add destination marker for each segment
        final endLat = segment.endLocation['latitude'] as double?;
        final endLng = segment.endLocation['longitude'] as double?;
        
        if (endLat != null && endLng != null) {
          final endPoint = LatLng(endLat, endLng);
          
          if (i == segments.length - 1) {
            // Final destination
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
            // Waypoint (reduce number of waypoints for performance)
            if (i % 2 == 0) { // Only show every other waypoint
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
        }
        
        // Add polyline for the segment (only for every other segment to reduce load)
        if (i % 2 == 0 || segments.length <= 3) { // Show all segments if there are 3 or fewer
          final segmentPoints = _getSegmentPoints(segment);
          if (segmentPoints.isNotEmpty) {
            _routePoints.add(segmentPoints);
            
            newPolylines.add(
              Polyline(
                polylineId: PolylineId('segment_$i'),
                points: segmentPoints,
                color: _getColorForTransportMode(segment.modeOfTransport),
                width: 3, // Reduced width from 5 to 3
                // Removed patterns to reduce rendering overhead
              ),
            );
          }
        }
      }
      
      // Add a moving vehicle marker (simulated)
      if (_routePoints.isNotEmpty && _routePoints[0].isNotEmpty) {
        final startPoint = _routePoints[0][0];
        newMarkers.add(
          Marker(
            markerId: const MarkerId('vehicle'),
            position: startPoint,
            infoWindow: const InfoWindow(title: 'Current Location'),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          ),
        );
      }
      
      // Update state only if still mounted
      if (mounted) {
        setState(() {
          _markers = newMarkers;
          _polylines = newPolylines;
        });
      }
    } catch (e) {
      debugPrint('Error creating markers and polylines: $e');
    } finally {
      // Add a small delay before allowing next draw to prevent rapid consecutive draws
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          _isDrawingRoute = false;
        }
      });
    }
  }

  List<LatLng> _getSegmentPoints(RouteSegment segment) {
    final points = <LatLng>[];
    
    final startLat = segment.startLocation['latitude'] as double?;
    final startLng = segment.startLocation['longitude'] as double?;
    final endLat = segment.endLocation['latitude'] as double?;
    final endLng = segment.endLocation['longitude'] as double?;
    
    if (startLat == null || startLng == null || endLat == null || endLng == null) {
      return points;
    }
    
    if (segment.routeDescription == 'straight_line_polyline' || segment.routeDescription.isEmpty) {
      points.add(LatLng(startLat, startLng));
      points.add(LatLng(endLat, endLng));
    } else {
      try {
        final String googleMapsApiKey = dotenv.env['GOOGLE_GEOCODING_API_KEY'] ?? '';
        List<LatLng> decodedPoints = _decodePolyline(segment.routeDescription);
        // Aggressively simplify points to prevent performance issues
        points.addAll(_simplifyPoints(decodedPoints, 20)); // Reduced to 20 points max
      } catch (e) {
        debugPrint('Failed to decode polyline, using straight line: $e');
        points.add(LatLng(startLat, startLng));
        points.add(LatLng(endLat, endLng));
      }
    }
    
    return points;
  }

  // More aggressive polyline simplification using Douglas-Peucker algorithm approximation
  List<LatLng> _simplifyPoints(List<LatLng> points, int maxPoints) {
    if (points.length <= maxPoints) {
      return points;
    }
    
    if (maxPoints < 2) {
      maxPoints = 2;
    }
    
    final simplified = <LatLng>[];
    
    // Always include first and last points
    if (points.isNotEmpty) {
      simplified.add(points.first);
    }
    
    if (maxPoints > 2 && points.length > 2) {
      // Calculate step size for intermediate points
      final step = (points.length - 1) / (maxPoints - 1);
      
      for (int i = 1; i < maxPoints - 1; i++) {
        final index = (i * step).round();
        if (index > 0 && index < points.length - 1) {
          simplified.add(points[index]);
        }
      }
    }
    
    if (points.length > 1) {
      simplified.add(points.last);
    }
    
    return simplified;
  }

  List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> poly = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      LatLng p = LatLng(lat / 1E5, lng / 1E5);
      poly.add(p);
    }

    return poly;
  }

  void _adjustCameraToFitRoute(List<RouteSegment> segments) {
    if (mapController == null || segments.isEmpty) {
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
      return;
    }

    double minLat = positions.map((p) => p.latitude).reduce((a, b) => a < b ? a : b);
    double maxLat = positions.map((p) => p.latitude).reduce((a, b) => a > b ? a : b);
    double minLng = positions.map((p) => p.longitude).reduce((a, b) => a < b ? a : b);
    double maxLng = positions.map((p) => p.longitude).reduce((a, b) => a > b ? a : b);

    double latPadding = (maxLat - minLat) * 0.2;
    double lngPadding = (maxLng - minLng) * 0.2;

    final bounds = LatLngBounds(
      southwest: LatLng(minLat - latPadding, minLng - lngPadding),
      northeast: LatLng(maxLat + latPadding, maxLng + lngPadding),
    );

    // Use shorter animation duration for better performance
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mapController != null && mounted) {
        try {
          mapController!.animateCamera(
            CameraUpdate.newLatLngBounds(bounds, 80.0),
          );
        } catch (e) {
          debugPrint('Error with bounds camera update: $e');
          try {
            final center = LatLng(
              (minLat + maxLat) / 2,
              (minLng + maxLng) / 2,
            );
            mapController!.animateCamera(
              CameraUpdate.newLatLngZoom(center, 8.0),
            );
          } catch (fallbackError) {
            debugPrint('Fallback camera update also failed: $fallbackError');
          }
        }
      }
    });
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

  Widget _buildShipmentInfoCard(Shipment shipment) {
    final shortestPath = shipment.availableRoutes?.shortestPath ?? [];
    final totalDistance = shortestPath.fold(0.0, (sum, seg) => sum + seg.distance);
    final totalDuration = shortestPath.fold(
      Duration.zero, 
      (sum, seg) => sum + seg.estimatedDeliveryTime.difference(shipment.createdAt)
    );
    
    // Calculate current progress
    String progressInfo = 'Initializing...';
    if (_routePoints.isNotEmpty) {
      final totalPoints = _routePoints.fold(0, (sum, segment) => sum + segment.length);
      final currentProgress = (_currentSegmentIndex * 100) + _currentPointIndex;
      final progressPercent = (currentProgress / totalPoints * 100).clamp(0, 100).toInt();
      progressInfo = '$progressPercent% completed';
    }
    
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Shipment Details',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 20),
            _buildInfoRow(Icons.inventory_2, 'Volume:', '${shipment.volumeCubicMeters.toStringAsFixed(2)} m³'),
            _buildInfoRow(Icons.location_on, 'From:', shipment.originCountryName),
            _buildInfoRow(Icons.location_pin, 'To:', shipment.destinationCountryName),
            _buildInfoRow(Icons.map, 'Distance:', _formatDistance(totalDistance)),
            _buildInfoRow(Icons.timer, 'Estimated Duration:', _formatDuration(totalDuration)),
            _buildInfoRow(Icons.info, 'Status:', shipment.status.replaceAll('_', ' ').toUpperCase()),
            _buildInfoRow(Icons.speed, 'Progress:', progressInfo),
            if (shipment.updatedAt != null)
              _buildInfoRow(
                Icons.update, 
                'Last Updated:', 
                '${shipment.updatedAt!.hour}:${shipment.updatedAt!.minute.toString().padLeft(2, '0')}'
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: primaryDark),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingStatus(Shipment shipment) {
    String statusText = '';
    Color statusColor = Colors.grey;
    
    switch (shipment.status) {
      case 'pending_options':
        statusText = 'Preparing Route';
        statusColor = warningOrange;
        break;
      case 'route_found':
        statusText = 'Route Ready';
        statusColor = infoBlue;
        break;
      case 'booked':
        statusText = 'In Transit';
        statusColor = successGreen;
        break;
      case 'delivered':
        statusText = 'Delivered';
        statusColor = successGreen;
        break;
      case 'cancelled':
        statusText = 'Cancelled';
        statusColor = errorRed;
        break;
      default:
        statusText = shipment.status.replaceAll('_', ' ').toUpperCase();
        statusColor = Colors.grey;
    }
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.circle, color: statusColor, size: 16),
          const SizedBox(width: 8),
          Text(
            'Status: $statusText',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: statusColor,
            ),
          ),
          const Spacer(),
          const Icon(Icons.circle, color: successGreen, size: 12),
          const SizedBox(width: 4),
          const Text(
            'Live',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: successGreen,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.circle,
            color: successGreen,
            size: 12,
          ),
        ],
      ),
    );
  }

  void _updateVehiclePosition() {
    if (!_isMapReady || mapController == null || _routePoints.isEmpty || _isDrawingRoute) {
      return;
    }
    
    // Move to next point (skip more points to reduce frequency)
    bool positionUpdated = false;
    for (int i = 0; i < 5; i++) { // Skip 5 points at a time for smoother animation and less load
      if (_currentSegmentIndex < _routePoints.length) {
        if (_currentPointIndex < _routePoints[_currentSegmentIndex].length - 1) {
          _currentPointIndex++;
          positionUpdated = true;
        } else {
          // Move to next segment
          if (_currentSegmentIndex < _routePoints.length - 1) {
            _currentSegmentIndex++;
            _currentPointIndex = 0;
            positionUpdated = true;
          } else {
            // Reached destination, reset for continuous loop
            _currentSegmentIndex = 0;
            _currentPointIndex = 0;
            positionUpdated = true;
          }
        }
      }
    }
    
    // Update vehicle marker position only if position changed
    if (positionUpdated && 
        _currentSegmentIndex < _routePoints.length && 
        _currentPointIndex < _routePoints[_currentSegmentIndex].length) {
      final currentPosition = _routePoints[_currentSegmentIndex][_currentPointIndex];
      
      // Only update markers if not already updating
      if (!_isDrawingRoute) {
        // Batch state updates to reduce rebuilds
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_isDrawingRoute) {
            setState(() {
              _isDrawingRoute = true;
              _markers = _markers.where((marker) => marker.markerId.value != 'vehicle').toSet();
              _markers.add(
                Marker(
                  markerId: const MarkerId('vehicle'),
                  position: currentPosition,
                  infoWindow: const InfoWindow(title: 'Current Location'),
                  icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
                ),
              );
            });
            
            // Move camera less frequently to reduce load
            if ((_currentPointIndex + _currentSegmentIndex) % 10 == 0) {
              try {
                mapController?.animateCamera(
                  CameraUpdate.newLatLng(currentPosition),
                  duration: const Duration(milliseconds: 300),
                );
              } catch (e) {
                debugPrint('Error moving camera: $e');
              }
            }
            
            // Reset drawing flag after a short delay
            Future.delayed(const Duration(milliseconds: 300), () {
              if (mounted) {
                setState(() {
                  _isDrawingRoute = false;
                });
              }
            });
          }
        });
      }
    }
  }

  Widget _buildGoogleMapWidget() {
    try {
      // Get platform-specific configuration
      final mapConfig = GoogleMapsService.getMapConfiguration();
      
      return GoogleMap(
        key: const ValueKey('live_tracking_map'),
        initialCameraPosition: const CameraPosition(
          target: LatLng(20.5937, 78.9629),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Tracking'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshTrackingData,
          ),
        ],
      ),
      body: _currentShipment.id == null
          ? const Center(child: Text('Invalid shipment'))
          : StreamBuilder<Shipment>(
              stream: _shipmentStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                
                final shipment = snapshot.hasData ? snapshot.data! : _currentShipment;
                
                return Column(
                  children: [
                    _buildTrackingStatus(shipment),
                    _buildShipmentInfoCard(shipment),
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: primaryDark, width: 2),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: _buildGoogleMapWidget(),
                        ),
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.info, size: 16, color: Colors.grey),
                          SizedBox(width: 8),
                          Text(
                            'Optimized tracking - updates every 15s',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}