import 'package:flutter/material.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/models/route_segment.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'dart:async';
import 'package:logistics_supply_app/services/google_maps_service.dart';
import 'dart:math' show pi, sin, cos, sqrt, atan2;

class DedicatedTrackingScreen extends StatefulWidget {
  final Shipment shipment;

  const DedicatedTrackingScreen({super.key, required this.shipment});

  @override
  State<DedicatedTrackingScreen> createState() => _DedicatedTrackingScreenState();
}

class _DedicatedTrackingScreenState extends State<DedicatedTrackingScreen> {
  GoogleMapController? mapController;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  
  bool _isMapReady = false;
  bool _isDrawingRoute = false;
  String _selectedRoutePreference = 'Shortest Path';
  
  // Add throttling variables to prevent excessive rebuilds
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
    _selectedRoutePreference = widget.shipment.routePreference ?? 'Shortest Path';
    
    debugPrint('Initializing DedicatedTrackingScreen');
    debugPrint('Shipment ID: ${widget.shipment.id}');
    debugPrint('Available routes: ${widget.shipment.availableRoutes != null}');
    if (widget.shipment.availableRoutes != null) {
      debugPrint('Shortest path segments: ${widget.shipment.availableRoutes!.shortestPath.length}');
      debugPrint('Safest path segments: ${widget.shipment.availableRoutes!.safestPath.length}');
    } else {
      debugPrint('No available routes in shipment data');
    }
    debugPrint('Selected route preference: $_selectedRoutePreference');
    
    // Add periodic cleanup
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        // Try to draw route after first frame, but only once
        if (!_routeDrawn) {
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
    debugPrint('Cleaning up map resources');
    if (_mapUpdateCounter > MAX_MAP_UPDATES) {
      _mapUpdateCounter = 0;
      _lastMapUpdate = DateTime.now().subtract(const Duration(seconds: 10)); // Reset timer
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
          _drawRouteOnMap();
        }
      });
    }).catchError((error) {
      // Handle error silently in production
    });
  }

  void _drawRouteOnMap() {
    // Prevent excessive calls
    if (_routeDrawn) {
      return;
    }
    
    // Time-based throttling
    final now = DateTime.now();
    final timeSinceLastUpdate = now.difference(_lastMapUpdate).inMilliseconds;
    if (timeSinceLastUpdate < MIN_UPDATE_INTERVAL) {
      return;
    }
    
    // Buffer management
    _mapUpdateCounter++;
    if (_mapUpdateCounter > MAX_MAP_UPDATES) {
      _routeDrawn = true; // Mark as drawn to prevent further attempts
      return;
    }
    
    _lastMapUpdate = now;
    
    if (!_isMapReady || mapController == null || _isDrawingRoute || !mounted) {
      return;
    }
    
    if (widget.shipment.availableRoutes == null) {
      _routeDrawn = true;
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
      _routeDrawn = true;
      // Even if no segments, try to show markers for origin and destination
      if (segmentsToDraw.isNotEmpty) {
        _isDrawingRoute = true;
        _createMarkersAndPolylines(segmentsToDraw);
        _isDrawingRoute = false;
      }
      return;
    }

    _isDrawingRoute = true;
    _routeDrawn = true; // Mark as drawn immediately to prevent multiple calls

    try {
      _createMarkersAndPolylines(segmentsToDraw);
      _adjustCameraToFitRoute(segmentsToDraw);
    } catch (e) {
      // Handle error silently in production
    } finally {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          _isDrawingRoute = false;
        }
      });
    }
  }

  void _createMarkersAndPolylines(List<RouteSegment> segments) {
    debugPrint('Creating markers and polylines for ${segments.length} segments');
    
    // Only update if there are actual changes
    final newMarkers = <Marker>{};
    final newPolylines = <Polyline>{};
    final allPoints = <LatLng>[];

    for (int i = 0; i < segments.length; i++) {
      final segment = segments[i];
      debugPrint('Processing segment $i: ${segment.startCountryName} -> ${segment.endCountryName}');
      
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
          debugPrint('Added origin marker at $startLat, $startLng');
        } else {
          debugPrint('Missing origin coordinates');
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
          debugPrint('Added destination marker at $endLat, $endLng');
        }
      } else {
        debugPrint('Missing destination coordinates');
      }
      
      // Create polyline for this segment
      final segmentPoints = _getOptimizedSegmentPoints(segment);
      debugPrint('Segment $i has ${segmentPoints.length} optimized points');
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
        debugPrint('Added polyline for segment $i with ${segmentPoints.length} points');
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
          debugPrint('Added straight line polyline for segment $i');
        } else {
          debugPrint('Cannot create polyline - missing coordinates');
        }
      }
    }

    debugPrint('Created ${newMarkers.length} markers and ${newPolylines.length} polylines');
    debugPrint('Total points: ${allPoints.length}');

    // Only update state if there are actual changes
    bool markersChanged = _markers.length != newMarkers.length || 
        !_markers.containsAll(newMarkers) || 
        !newMarkers.containsAll(_markers);
    
    bool polylinesChanged = _polylines.length != newPolylines.length || 
        !_polylines.containsAll(newPolylines) || 
        !newPolylines.containsAll(_polylines);
    
    if (markersChanged || polylinesChanged) {
      debugPrint('Markers or polylines changed, updating state');
      _markers = newMarkers;
      _polylines = newPolylines;
      
      if (mapController != null && mounted) {
        // Use a small delay to prevent excessive rebuilds
        Future.delayed(const Duration(milliseconds: 100), () {
          if (mounted) {
            setState(() {});
          }
        });
      }
    } else {
      debugPrint('No changes in markers or polylines, skipping state update');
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
    
    if (segment.routeDescription == 'straight_line_polyline' || segment.routeDescription.isEmpty) {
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
    debugPrint('Building DedicatedTrackingScreen');
    debugPrint('Shipment ID: ${widget.shipment.id}');
    debugPrint('Available routes: ${widget.shipment.availableRoutes != null}');
    if (widget.shipment.availableRoutes != null) {
      debugPrint('Shortest path segments: ${widget.shipment.availableRoutes!.shortestPath.length}');
      debugPrint('Safest path segments: ${widget.shipment.availableRoutes!.safestPath.length}');
    }
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shipment Tracking'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Map container - use stable key to prevent rebuilds
          Expanded(
            key: const ValueKey('map_container'),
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
          
          // Shipment info - use stable key to prevent rebuilds
          Expanded(
            key: const ValueKey('shipment_info'),
            flex: 2,
            child: Card(
              margin: const EdgeInsets.all(16),
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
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
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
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
                setState(() {});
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