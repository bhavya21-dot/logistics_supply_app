import 'package:flutter/material.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/models/route_segment.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'dart:async';
import 'package:logistics_supply_app/services/google_maps_service.dart';
import 'dart:math' show pi, sin, cos, sqrt, atan2;
import 'dart:convert';

class DedicatedTrackingScreen extends StatefulWidget {
  final Shipment shipment;
  final String? selectedRoutePreference; // Add selected route preference parameter

  const DedicatedTrackingScreen({super.key, required this.shipment, this.selectedRoutePreference});

  @override
  State<DedicatedTrackingScreen> createState() => _DedicatedTrackingScreenState();
}

class _DedicatedTrackingScreenState extends State<DedicatedTrackingScreen> {
  GoogleMapController? mapController;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  
  bool _isMapReady = false;
  bool _isDrawingRoute = false;
  String _selectedRoutePreference = 'Shortest Path'; // Will be initialized in initState
  
  // Buffer management
  int _mapUpdateCounter = 0;
  static const int MAX_MAP_UPDATES = 3;
  DateTime _lastMapUpdate = DateTime.now();
  static const int MIN_UPDATE_INTERVAL = 2000; // Increased to 2 seconds
  bool _routeDrawn = false; // Track if route has been drawn
  
  // Add keys for widget stability
  final GlobalKey _mapWidgetKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Use the passed selected route preference, or fall back to shipment's preference, or default to 'Shortest Path'
    _selectedRoutePreference = widget.selectedRoutePreference ?? 
                             widget.shipment.routePreference ?? 
                             'Shortest Path';
    
    // Add periodic cleanup
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        // Try to draw route after first frame, but only once
        if (!_routeDrawn) {
          // Reset the drawing state to ensure initial draw
          _mapUpdateCounter = 0;
          _lastMapUpdate = DateTime.now().subtract(const Duration(seconds: 10)); // Allow immediate redraw
          _drawRouteOnMap();
        }
        
        Timer.periodic(const Duration(seconds: 30), (timer) {
          if (mounted) {
            _cleanupMapResources();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    debugPrint('Disposing DedicatedTrackingScreen');
    mapController?.dispose();
    super.dispose();
  }
  
  void _cleanupMapResources() {
    if (_mapUpdateCounter > MAX_MAP_UPDATES) {
      _mapUpdateCounter = 0;
      _lastMapUpdate = DateTime.now().subtract(const Duration(seconds: 10)); // Reset timer
    }
  }

  // Method to update the route preference and redraw the route
  void _updateRoutePreference(String newPreference) {
    if (_selectedRoutePreference != newPreference) {
      setState(() {
        _selectedRoutePreference = newPreference;
        _routeDrawn = false; // Reset to allow redraw
        _mapUpdateCounter = 0; // Reset update counter
        _lastMapUpdate = DateTime.now().subtract(const Duration(seconds: 10)); // Allow immediate redraw
      });
      
      // Redraw the route with the new preference
      _drawRouteOnMap();
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    // Prevent multiple initializations
    if (mapController != null) {
      return;
    }
    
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
    ).then((_) {
      // Draw route after camera is set
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted && _isMapReady && !_routeDrawn) {
          // Reset the drawing state to ensure initial draw
          _mapUpdateCounter = 0;
          _lastMapUpdate = DateTime.now().subtract(const Duration(seconds: 10)); // Allow immediate redraw
          _drawRouteOnMap();
        }
      });
    }).catchError((error) {
      // Handle error silently in production
    });
  }

  void _drawRouteOnMap() {
    // Time-based throttling - but allow initial draw
    final now = DateTime.now();
    final timeSinceLastUpdate = now.difference(_lastMapUpdate).inMilliseconds;
    if (timeSinceLastUpdate < MIN_UPDATE_INTERVAL && _routeDrawn) {
      // Only apply throttling if route has already been drawn
      return;
    }
    
    // Buffer management - but allow initial draw
    if (_mapUpdateCounter > MAX_MAP_UPDATES && _routeDrawn) {
      // Only apply buffer limit if route has already been drawn
      return;
    }
    
    _lastMapUpdate = now;
    
    if (!_isMapReady || mapController == null || _isDrawingRoute || !mounted) {
      return;
    }
    
    if (widget.shipment.availableRoutes == null) {
      return;
    }
    
    final segmentsToDraw = _selectedRoutePreference == 'Safest Path'
        ? widget.shipment.availableRoutes!.safestPath
        : widget.shipment.availableRoutes!.shortestPath;

    // Check if we have valid segments with coordinates
    bool hasValidSegments = false;
    for (final segment in segmentsToDraw) {
      final startLat = segment.startLocation['latitude'] as double?;
      final startLng = segment.startLocation['longitude'] as double?;
      final endLat = segment.endLocation['latitude'] as double?;
      final endLng = segment.endLocation['longitude'] as double?;
      
      if (startLat != null && startLng != null && endLat != null && endLng != null) {
        hasValidSegments = true;
        break;
      }
    }
    
    if (segmentsToDraw.isEmpty || !hasValidSegments) {
      // Even if no segments, try to show markers for origin and destination
      if (segmentsToDraw.isNotEmpty) {
        _isDrawingRoute = true;
        _createMarkersAndPolylines(segmentsToDraw);
        _isDrawingRoute = false;
        _routeDrawn = true; // Mark as drawn after successful completion
      }
      return;
    }

    _isDrawingRoute = true;
    _mapUpdateCounter++; // Only increment counter for actual drawing attempts

    try {
      _createMarkersAndPolylines(segmentsToDraw);
      _adjustCameraToFitRoute(segmentsToDraw);
    } catch (e) {
      // Handle error silently in production
    } finally {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          _isDrawingRoute = false;
          _routeDrawn = true; // Mark as drawn after successful completion
        }
      });
    }
  }

  void _createMarkersAndPolylines(List<RouteSegment> segments) {
    // Create new sets for markers and polylines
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
        }
      }
      
      // Create polyline for this segment
      final segmentPoints = _getOptimizedSegmentPoints(segment);
      if (segmentPoints.isNotEmpty) {
        allPoints.addAll(segmentPoints);
        
        newPolylines.add(
          Polyline(
            polylineId: PolylineId('segment_$i'),
            points: segmentPoints,
            color: _getColorForTransportMode(segment.modeOfTransport),
            width: 6, // Increased width for better visibility
            geodesic: true, // Use geodesic for curved lines on map
            zIndex: 1, // Ensure polyline is visible above map
          ),
        );
      } else {
        // Fallback: Create straight line if no route description
        final startLat = segment.startLocation['latitude'] as double?;
        final startLng = segment.startLocation['longitude'] as double?;
        final endLat = segment.endLocation['latitude'] as double?;
        final endLng = segment.endLocation['longitude'] as double?;
        
        if (startLat != null && startLng != null && endLat != null && endLng != null) {
          final straightLinePoints = <LatLng>[
            LatLng(startLat, startLng),
            LatLng(endLat, endLng),
          ];
          
          newPolylines.add(
            Polyline(
              polylineId: PolylineId('straight_segment_$i'),
              points: straightLinePoints,
              color: _getColorForTransportMode(segment.modeOfTransport),
              width: 6,
              geodesic: true,
              zIndex: 1,
            ),
          );
        }
      }
    }

    // Update the map with new markers and polylines
    if (mapController != null && mounted) {
      setState(() {
        _markers = newMarkers;
        _polylines = newPolylines;
      });
    }
  }

  List<LatLng> _getOptimizedSegmentPoints(RouteSegment segment) {
    final points = <LatLng>[];
    
    final startLat = segment.startLocation['latitude'] as double?;
    final startLng = segment.startLocation['longitude'] as double?;
    final endLat = segment.endLocation['latitude'] as double?;
    final endLng = segment.endLocation['longitude'] as double?;
    
    if (startLat == null || startLng == null || endLat == null || endLng == null) {
      return points;
    }
    
    // Check if this is a flight segment by looking at the mode of transport
    final isFlight = segment.modeOfTransport.toLowerCase() == 'flight';
    
    if (isFlight) {
      // Handle flight routes with JSON format
      try {
        // Parse the JSON format for flight routes
        if (segment.routeDescription.isNotEmpty && segment.routeDescription != 'straight_line_polyline') {
          final List<dynamic> flightPoints = json.decode(segment.routeDescription);
          for (final point in flightPoints) {
            if (point is Map<String, dynamic>) {
              final lat = point['latitude'] as double?;
              final lng = point['longitude'] as double?;
              if (lat != null && lng != null) {
                points.add(LatLng(lat, lng));
              }
            }
          }
        } else {
          // Fallback to straight line
          points.add(LatLng(startLat, startLng));
          points.add(LatLng(endLat, endLng));
        }
      } catch (e) {
        // Fallback to straight line if parsing fails
        points.add(LatLng(startLat, startLng));
        points.add(LatLng(endLat, endLng));
      }
    } else if (segment.routeDescription == 'straight_line_polyline' || segment.routeDescription.isEmpty) {
      points.add(LatLng(startLat, startLng));
      points.add(LatLng(endLat, endLng));
    } else {
      try {
        // Decode polyline and optimize points to prevent buffer overflow
        List<PointLatLng> decodedPoints = PolylinePoints.decodePolyline(segment.routeDescription);
        
        // Aggressive point reduction to prevent buffer overflow
        // For very long routes, we need to be more aggressive
        final maxPoints = 20; // Reduced from 30 for better performance
        
        if (decodedPoints.isEmpty) {
          // Fallback to straight line
          points.add(LatLng(startLat, startLng));
          points.add(LatLng(endLat, endLng));
          return points;
        }
        
        // For shorter routes, use fewer points
        final step = (decodedPoints.length ~/ maxPoints).clamp(1, decodedPoints.length);
        
        final optimizedPoints = <PointLatLng>[];
        for (int i = 0; i < decodedPoints.length; i += step) {
          optimizedPoints.add(decodedPoints[i]);
          if (optimizedPoints.length >= maxPoints) break;
        }
        
        // Always include the last point
        if (decodedPoints.isNotEmpty && (optimizedPoints.isEmpty || !optimizedPoints.contains(decodedPoints.last))) {
          optimizedPoints.add(decodedPoints.last);
        }
        
        for (var point in optimizedPoints) {
          points.add(LatLng(point.latitude, point.longitude));
        }
      } catch (e) {
        // Fallback to straight line if decoding fails
        points.add(LatLng(startLat, startLng));
        points.add(LatLng(endLat, endLng));
      }
    }
    
    return points;
  }
  
  // Helper method to calculate distance between two points
  double _calculateDistance(double lat1, double lng1, double lat2, double lng2) {
    const R = 6371000; // Earth radius in meters
    final dLat = _degreesToRadians(lat2 - lat1);
    final dLon = _degreesToRadians(lng2 - lng1);
    final a = 
      sin(dLat / 2) * sin(dLat / 2) +
      cos(_degreesToRadians(lat1)) * cos(_degreesToRadians(lat2)) * 
      sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }
  
  double _degreesToRadians(double degrees) {
    return degrees * (pi / 180);
  }

  Color _getColorForTransportMode(String mode) {
    switch (mode.toLowerCase()) {
      case 'flight':
        return Colors.blue;
      case 'train':
        return Colors.orange;
      case 'road':
        return Colors.green;
      default:
        return Colors.black;
    }
  }

  void _adjustCameraToFitRoute(List<RouteSegment> segments) {
    debugPrint('Adjusting camera to fit ${segments.length} segments');
    if (mapController == null || segments.isEmpty || !mounted) {
      debugPrint('Cannot adjust camera - controller: ${mapController != null}, segments: ${segments.length}, mounted: $mounted');
      return;
    }

    final positions = <LatLng>[];
    for (final seg in segments) {
      final start = seg.startLocation;
      final end = seg.endLocation;
      debugPrint('Segment start: ${start['latitude']}, ${start['longitude']}');
      debugPrint('Segment end: ${end['latitude']}, ${end['longitude']}');
      if (start.isNotEmpty && start['latitude'] != null && start['longitude'] != null) {
        positions.add(LatLng(start['latitude']!, start['longitude']!));
      }
      if (end.isNotEmpty && end['latitude'] != null && end['longitude'] != null) {
        positions.add(LatLng(end['latitude']!, end['longitude']!));
      }
    }
    
    debugPrint('Total positions for camera: ${positions.length}');
    if (positions.isEmpty) {
      debugPrint('No positions to adjust camera to');
      return;
    }

    double minLat = positions.map((p) => p.latitude).reduce((a, b) => a < b ? a : b);
    double maxLat = positions.map((p) => p.latitude).reduce((a, b) => a > b ? a : b);
    double minLng = positions.map((p) => p.longitude).reduce((a, b) => a < b ? a : b);
    double maxLng = positions.map((p) => p.longitude).reduce((a, b) => a > b ? a : b);

    debugPrint('Bounds - Lat: $minLat to $maxLat, Lng: $minLng to $maxLng');

    // For Indian metros, use smaller padding to zoom in more closely
    double latPadding = (maxLat - minLat) * 0.1;
    double lngPadding = (maxLng - minLng) * 0.1;

    final bounds = LatLngBounds(
      southwest: LatLng(minLat - latPadding, minLng - lngPadding),
      northeast: LatLng(maxLat + latPadding, maxLng + lngPadding),
    );

    // Add a delay to prevent camera adjustments during map initialization
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mapController != null && mounted && !_isDrawingRoute) {
        debugPrint('Animating camera to bounds');
        try {
          mapController!.animateCamera(
            CameraUpdate.newLatLngBounds(bounds, 60.0),
          ).then((_) {
            debugPrint('Camera animation to bounds completed');
          }).catchError((error) {
            debugPrint('Camera animation to bounds failed: $error');
          });
        } catch (e) {
          debugPrint('Error with bounds camera update: $e');
          try {
            final center = LatLng(
              (minLat + maxLat) / 2,
              (minLng + maxLng) / 2,
            );
            debugPrint('Trying fallback camera update to center: $center');
            // For Indian metros, use a higher zoom level
            mapController!.animateCamera(
              CameraUpdate.newLatLngZoom(center, 8.0), // Higher zoom for better detail
            ).then((_) {
              debugPrint('Fallback camera animation completed');
            }).catchError((error) {
              debugPrint('Fallback camera animation failed: $error');
            });
          } catch (fallbackError) {
            debugPrint('Fallback camera update also failed: $fallbackError');
          }
        }
      } else {
        debugPrint('Cannot animate camera - controller: ${mapController != null}, mounted: $mounted, drawing: $_isDrawingRoute');
      }
    });
  }

  void _resetRouteDrawingState() {
    debugPrint('Resetting route drawing state');
    _routeDrawn = false;
    _mapUpdateCounter = 0;
    _lastMapUpdate = DateTime.now().subtract(const Duration(seconds: 10)); // Allow immediate redraw
  }
  
  void _forceRedrawRoute() {
    debugPrint('Forcing route redraw');
    _resetRouteDrawingState();
    if (_isMapReady && mapController != null && mounted) {
      _drawRouteOnMap();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shipment Tracking'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // For very narrow screens, use a vertical layout
          if (constraints.maxWidth < 600) {
            return Column(
              children: [
                // Route preference selector
                if (widget.shipment.availableRoutes?.shortestPath.isNotEmpty == true && 
                    widget.shipment.availableRoutes?.safestPath.isNotEmpty == true) ...[
                  Container(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Route: ', style: TextStyle(fontWeight: FontWeight.bold)),
                        DropdownButton<String>(
                          value: _selectedRoutePreference,
                          items: const [
                            DropdownMenuItem(
                              value: 'Shortest Path',
                              child: Text('Shortest Path'),
                            ),
                            DropdownMenuItem(
                              value: 'Safest Path',
                              child: Text('Safest Path'),
                            ),
                          ],
                          onChanged: (String? newValue) {
                            if (newValue != null) {
                              _updateRoutePreference(newValue);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
                
                // Map container - take most of the space
                Expanded(
                  flex: 3,
                  child: Card(
                    margin: const EdgeInsets.all(16),
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: _buildGoogleMapWidget(),
                    ),
                  ),
                ),
                
                // Shipment info - scrollable
                Expanded(
                  flex: 2,
                  child: Card(
                    margin: const EdgeInsets.all(16),
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Shipment Details',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildShipmentInfoRow(
                              context,
                              'Origin',
                              widget.shipment.originCountryName,
                            ),
                            const SizedBox(height: 8),
                            _buildShipmentInfoRow(
                              context,
                              'Destination',
                              widget.shipment.destinationCountryName,
                            ),
                            const SizedBox(height: 8),
                            _buildShipmentInfoRow(
                              context,
                              'Status',
                              widget.shipment.status ?? 'Unknown',
                            ),
                            const SizedBox(height: 8),
                            _buildShipmentInfoRow(
                              context,
                              'Preference',
                              widget.shipment.routePreference ?? 'Not selected',
                            ),
                            const SizedBox(height: 8),
                            // Add debug info
                            _buildShipmentInfoRow(
                              context,
                              'Routes Available',
                              (widget.shipment.availableRoutes != null).toString(),
                            ),
                            if (widget.shipment.availableRoutes != null) ...[
                              _buildShipmentInfoRow(
                                context,
                                'Shortest Path Segments',
                                widget.shipment.availableRoutes!.shortestPath.length.toString(),
                              ),
                              _buildShipmentInfoRow(
                                context,
                                'Safest Path Segments',
                                widget.shipment.availableRoutes!.safestPath.length.toString(),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Route Segments:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 12),
                              // Show details for the currently selected route
                              ...() {
                                final segments = _selectedRoutePreference == 'Safest Path'
                                    ? widget.shipment.availableRoutes!.safestPath
                                    : widget.shipment.availableRoutes!.shortestPath;
                                
                                return List<Widget>.generate(segments.length, (index) {
                                  final segment = segments[index];
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.surface,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Segment ${index + 1}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: Theme.of(context).colorScheme.primary,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        _buildShipmentInfoRow(
                                          context,
                                          'From',
                                          segment.startCity != null && segment.startSector != null
                                              ? '${segment.startSector}, ${segment.startCity}'
                                              : (segment.startCity ?? segment.startCountryName),
                                        ),
                                        _buildShipmentInfoRow(
                                          context,
                                          'To',
                                          segment.endCity != null && segment.endSector != null
                                              ? '${segment.endSector}, ${segment.endCity}'
                                              : (segment.endCity ?? segment.endCountryName),
                                        ),
                                        _buildShipmentInfoRow(
                                          context,
                                          'Mode',
                                          segment.modeOfTransport,
                                        ),
                                        _buildShipmentInfoRow(
                                          context,
                                          'Distance',
                                          '${segment.distance.toStringAsFixed(2)} km',
                                        ),
                                        _buildShipmentInfoRow(
                                          context,
                                          'Cost',
                                          '${segment.estimatedCost.toStringAsFixed(2)}',
                                        ),
                                      ],
                                    ),
                                  );
                                });
                              }(),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          } else {
            // For wider screens, use a horizontal layout
            return Row(
              children: [
                // Left side - map and route selector
                Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      // Route preference selector
                      if (widget.shipment.availableRoutes?.shortestPath.isNotEmpty == true && 
                          widget.shipment.availableRoutes?.safestPath.isNotEmpty == true) ...[
                        Container(
                          padding: const EdgeInsets.all(16.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('Route: ', style: TextStyle(fontWeight: FontWeight.bold)),
                              DropdownButton<String>(
                                value: _selectedRoutePreference,
                                items: const [
                                  DropdownMenuItem(
                                    value: 'Shortest Path',
                                    child: Text('Shortest Path'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Safest Path',
                                    child: Text('Safest Path'),
                                  ),
                                ],
                                onChanged: (String? newValue) {
                                  if (newValue != null) {
                                    _updateRoutePreference(newValue);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                      
                      // Map container
                      Expanded(
                        child: Card(
                          margin: const EdgeInsets.all(16),
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: _buildGoogleMapWidget(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Right side - shipment info
                Expanded(
                  flex: 1,
                  child: Card(
                    margin: const EdgeInsets.all(16),
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Shipment Details',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildShipmentInfoRow(
                              context,
                              'Origin',
                              widget.shipment.originCountryName,
                            ),
                            const SizedBox(height: 8),
                            _buildShipmentInfoRow(
                              context,
                              'Destination',
                              widget.shipment.destinationCountryName,
                            ),
                            const SizedBox(height: 8),
                            _buildShipmentInfoRow(
                              context,
                              'Status',
                              widget.shipment.status ?? 'Unknown',
                            ),
                            const SizedBox(height: 8),
                            _buildShipmentInfoRow(
                              context,
                              'Preference',
                              widget.shipment.routePreference ?? 'Not selected',
                            ),
                            const SizedBox(height: 8),
                            // Add debug info
                            _buildShipmentInfoRow(
                              context,
                              'Routes Available',
                              (widget.shipment.availableRoutes != null).toString(),
                            ),
                            if (widget.shipment.availableRoutes != null) ...[
                              _buildShipmentInfoRow(
                                context,
                                'Shortest Path Segments',
                                widget.shipment.availableRoutes!.shortestPath.length.toString(),
                              ),
                              _buildShipmentInfoRow(
                                context,
                                'Safest Path Segments',
                                widget.shipment.availableRoutes!.safestPath.length.toString(),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Route Segments:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              // Show details for the currently selected route
                              ...() {
                                final segments = _selectedRoutePreference == 'Safest Path'
                                    ? widget.shipment.availableRoutes!.safestPath
                                    : widget.shipment.availableRoutes!.shortestPath;
                                
                                return List<Widget>.generate(segments.length, (index) {
                                  final segment = segments[index];
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Segment ${index + 1}:',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      _buildShipmentInfoRow(
                                        context,
                                        '  From',
                                        segment.startCity != null && segment.startSector != null
                                            ? '${segment.startSector}, ${segment.startCity}'
                                            : (segment.startCity ?? segment.startCountryName),
                                      ),
                                      _buildShipmentInfoRow(
                                        context,
                                        '  To',
                                        segment.endCity != null && segment.endSector != null
                                            ? '${segment.endSector}, ${segment.endCity}'
                                            : (segment.endCity ?? segment.endCountryName),
                                      ),
                                      _buildShipmentInfoRow(
                                        context,
                                        '  Mode',
                                        segment.modeOfTransport,
                                      ),
                                      _buildShipmentInfoRow(
                                        context,
                                        '  Distance',
                                        '${segment.distance.toStringAsFixed(2)} km',
                                      ),
                                      _buildShipmentInfoRow(
                                        context,
                                        '  Cost',
                                        '${segment.estimatedCost.toStringAsFixed(2)}',
                                      ),
                                      const SizedBox(height: 8),
                                      if (index < segments.length - 1)
                                        const Divider(height: 16),
                                    ],
                                  );
                                });
                              }(),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
        },
      ),
    );
  }

  Widget _buildShipmentInfoRow(BuildContext context, String label, String value) {
    return Row(
      children: [
        Text(
          '$label: ',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        Expanded(
          child: Text(value),
        ),
      ],
    );
  }

  Widget _buildGoogleMapWidget() {
    try {
      final mapConfig = GoogleMapsService.getMapConfiguration();
      
      debugPrint('Building GoogleMap widget');
      debugPrint('API Key: ${GoogleMapsService.getApiKey()}');
      debugPrint('Markers count: ${_markers.length}');
      debugPrint('Polylines count: ${_polylines.length}');
      
      return GoogleMap(
        key: _mapWidgetKey, // Use stable key
        initialCameraPosition: const CameraPosition(
          target: LatLng(20.5937, 78.9629),
          zoom: 5.0,
        ),
        onMapCreated: _onMapCreated,
        markers: Set<Marker>.of(_markers), // Create a new Set to ensure change detection
        polylines: Set<Polyline>.of(_polylines), // Create a new Set to ensure change detection
        myLocationButtonEnabled: mapConfig['myLocationButtonEnabled'] as bool,
        zoomControlsEnabled: mapConfig['zoomControlsEnabled'] as bool,
        mapType: mapConfig['mapType'] as MapType,
        compassEnabled: mapConfig['compassEnabled'] as bool,
        rotateGesturesEnabled: mapConfig['rotateGesturesEnabled'] as bool,
        scrollGesturesEnabled: mapConfig['scrollGesturesEnabled'] as bool,
        tiltGesturesEnabled: mapConfig['tiltGesturesEnabled'] as bool,
        zoomGesturesEnabled: mapConfig['zoomGesturesEnabled'] as bool,
        liteModeEnabled: false,
        buildingsEnabled: true,
        trafficEnabled: false,
        indoorViewEnabled: false,
        padding: const EdgeInsets.all(0),
        minMaxZoomPreference: const MinMaxZoomPreference(2.0, 18.0),
        onCameraMoveStarted: () {
          debugPrint('Camera move started');
        },
        onCameraMove: (position) {
          // Avoid excessive logging
          // debugPrint('Camera moving to ${position.target}');
        },
        onCameraIdle: () {
          debugPrint('Camera idle');
          // Only refresh if needed and not already drawing
          if (_isMapReady && !_isDrawingRoute && _routeDrawn) {
            // Use a longer delay to prevent flickering
            Future.delayed(const Duration(milliseconds: 300), () {
              if (mounted && !_isDrawingRoute) {
                // Just trigger a rebuild if markers/polylines changed
                // Don't redraw the entire route
                setState(() {
                  // Force rebuild of the GoogleMap widget
                });
              }
            });
          }
        },
      );
    } catch (e, stackTrace) {
      debugPrint('Error initializing tracking map: $e');
      debugPrint('Stack trace: $stackTrace');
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
              'Please check your internet connection',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Error: $e',
              style: const TextStyle(
                fontSize: 10,
                color: Colors.red,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
  }
}