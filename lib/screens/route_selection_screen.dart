import 'package:flutter/material.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'dart:math';
import 'package:logistics_supply_app/models/route_segment.dart';
import 'package:logistics_supply_app/utils/string_extensions.dart';

class RouteSelectionScreen extends StatefulWidget {
  final Shipment shipment;

  const RouteSelectionScreen({super.key, required this.shipment});

  @override
  State<RouteSelectionScreen> createState() => _RouteSelectionScreenState();
}

class _RouteSelectionScreenState extends State<RouteSelectionScreen> {
  late final DataService _dataService;
  late Shipment _currentShipment;
  String _selectedRoutePreference = 'Shortest Path';

  GoogleMapController? mapController;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};

  bool _isMapReady = false;
  bool _hasDrawnRoute = false;

  @override
  void initState() {
    super.initState();
    _dataService = DataService(appId: DefaultFirebaseOptions.currentPlatform.appId);
    _currentShipment = widget.shipment;
    _selectedRoutePreference = widget.shipment.routePreference ?? 'Shortest Path';

    _dataService.getShipmentStreamWithUserId(widget.shipment.userId, widget.shipment.id!).listen((snapshot) {
      if (snapshot.exists) {
        final updatedShipment = Shipment.fromFirestore(snapshot);
        setState(() {
          _currentShipment = updatedShipment;
          _hasDrawnRoute = false;
        });
        _drawRouteOnMap();
      }
    });
  }

  @override
  void dispose() {
    mapController?.dispose();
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

  Future<void> _updateRoutePreference(String newPreference) async {
    setState(() {
      _selectedRoutePreference = newPreference;
      _hasDrawnRoute = false; // Trigger map redraw
    });
    _drawRouteOnMap();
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
                ...selectedSegments.map((segment) {
                  final index = selectedSegments.indexOf(segment);
                  return _buildSegmentPriceCard(segment, index, Theme.of(dialogContext).colorScheme.secondary);
                }).toList(),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total Cost:', style: Theme.of(dialogContext).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    Text(
                      '€${totalCost.toStringAsFixed(2)}',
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

    final bool? confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Cancellation'),
          content: const Text('Are you sure you want to cancel this shipment? This action cannot be undone.'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('No'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Yes', style: TextStyle(color: Colors.white)),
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
    setState(() {
      _isMapReady = true;
    });

    Future.delayed(const Duration(milliseconds: 1000), () {
      _drawRouteOnMap();
    });
  }

  void _drawRouteOnMap() {
    if (!_isMapReady || mapController == null || _hasDrawnRoute) {
      debugPrint('Map not ready or route already drawn. Ready: $_isMapReady, Controller: ${mapController != null}, HasDrawn: $_hasDrawnRoute');
      return;
    }
    
    final segmentsToDraw = _selectedRoutePreference == 'Safest Path'
        ? _currentShipment.availableRoutes?.safestPath
        : _currentShipment.availableRoutes?.shortestPath;

    if (segmentsToDraw == null || segmentsToDraw.isEmpty) {
      debugPrint('No route segments available for selected preference');
      return;
    }

    debugPrint('Drawing route with ${segmentsToDraw.length} segments for $_selectedRoutePreference');

    try {
      _createMarkersAndPolylines(segmentsToDraw);
      _adjustCameraToFitRoute(segmentsToDraw);

      setState(() {
        _hasDrawnRoute = true;
      });
    } catch (e) {
      debugPrint('Error drawing route: $e');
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
              infoWindow: InfoWindow(title: 'Origin', snippet: segment.startCountryName),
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
              infoWindow: InfoWindow(title: 'Destination', snippet: segment.endCountryName),
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
            ),
          );
        } else {
          newMarkers.add(
            Marker(
              markerId: MarkerId('waypoint_$i'),
              position: endPoint,
              infoWindow: InfoWindow(title: 'Waypoint', snippet: segment.endCountryName),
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

    setState(() {
      _markers = newMarkers;
      _polylines = newPolylines;
    });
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
        PolylinePoints polylinePoints = PolylinePoints();
        List<PointLatLng> decodedPoints = polylinePoints.decodePolyline(segment.routeDescription);
        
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
    if (mapController == null || segments.isEmpty) {
      return;
    }

    final positions = <LatLng>[];
    for (final seg in segments) {
      final start = seg.startLocation;
      final end = seg.endLocation;
      if (start.isNotEmpty) {
        positions.add(LatLng(start['latitude']!, start['longitude']!));
      }
      if (end.isNotEmpty) {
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

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mapController != null) {
        try {
          mapController!.animateCamera(
            CameraUpdate.newLatLngBounds(bounds, 80.0),
          );
        } catch (e) {
          debugPrint('Error with bounds camera update: $e');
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
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentPriceCard(RouteSegment segment, int index, Color color) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Segment ${index + 1}: ${segment.startCountryName} to ${segment.endCountryName}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text('Mode: ${segment.modeOfTransport}'),
                ],
              ),
            ),
            Text(
              '€${segment.estimatedCost.toStringAsFixed(2)}',
              style: TextStyle(fontWeight: FontWeight.bold, color: color),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteOptionCard({
    required String title,
    required List<RouteSegment> segments,
    required double totalCost,
    required double totalDistance,
    required Duration totalDuration,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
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
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  if (isSelected) const Icon(Icons.check_circle, color: Colors.green),
                ],
              ),
              const Divider(),
              _buildInfoRow(context, Icons.map, 'Distance:', _formatDistance(totalDistance)),
              _buildInfoRow(context, Icons.timer, 'Duration:', _formatDuration(totalDuration)),
              _buildInfoRow(context, Icons.price_change, 'Cost:', '€${totalCost.toStringAsFixed(2)}'),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shortestPath = _currentShipment.availableRoutes?.shortestPath ?? [];
    final safestPath = _currentShipment.availableRoutes?.safestPath ?? [];
    
    final shortestPathCost = shortestPath.fold(0.0, (sum, seg) => sum + seg.estimatedCost);
    final safestPathCost = safestPath.fold(0.0, (sum, seg) => sum + seg.estimatedCost);
    
    final shortestPathDistance = shortestPath.fold(0.0, (sum, seg) => sum + seg.distance);
    final safestPathDistance = safestPath.fold(0.0, (sum, seg) => sum + seg.distance);
    
    final shortestPathDuration = shortestPath.fold(Duration.zero, (sum, seg) => sum + seg.estimatedDeliveryTime.difference(_currentShipment.createdAt));
    final safestPathDuration = safestPath.fold(Duration.zero, (sum, seg) => sum + seg.estimatedDeliveryTime.difference(_currentShipment.createdAt));

    final selectedRouteSegments = _selectedRoutePreference == 'Safest Path'
        ? safestPath
        : shortestPath;

    final bool isBooked = _currentShipment.status == 'booked';
    final bool isCancelled = _currentShipment.status == 'cancelled';
    final bool canSelectRoute = !isBooked && !isCancelled && shortestPath.isNotEmpty;
    final bool canCancel = isBooked &&
        _currentShipment.createdAt.add(const Duration(hours: 2)).isAfter(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shipment Details & Route'),
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _dataService.getShipmentStreamWithUserId(widget.shipment.userId, widget.shipment.id!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Shipment not found.'));
          }

          _currentShipment = Shipment.fromFirestore(snapshot.data!);

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_isMapReady && !_hasDrawnRoute) {
              _drawRouteOnMap();
            }
          });

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (shortestPath.isNotEmpty && safestPath.isNotEmpty) ...[
                  const Text('Select a Route Option:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _buildRouteOptionCard(
                          title: 'Shortest Path',
                          segments: shortestPath,
                          totalCost: shortestPathCost,
                          totalDistance: shortestPathDistance,
                          totalDuration: shortestPathDuration,
                          isSelected: _selectedRoutePreference == 'Shortest Path',
                          onTap: () => _updateRoutePreference('Shortest Path'),
                        ),
                      ),
                      Expanded(
                        child: _buildRouteOptionCard(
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
                  ),
                  const SizedBox(height: 20),
                ],
                
                Text(
                  'Route Map View',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 300,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Theme.of(context).primaryColor, width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: GoogleMap(
                      key: ValueKey(_currentShipment.id),
                      initialCameraPosition: const CameraPosition(
                        target: LatLng(0, 0),
                        zoom: 2,
                      ),
                      onMapCreated: _onMapCreated,
                      markers: _markers,
                      polylines: _polylines,
                      myLocationButtonEnabled: false,
                      zoomControlsEnabled: true,
                      mapType: MapType.normal,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  margin: const EdgeInsets.only(bottom: 20),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Shipment Actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const Divider(height: 20),
                        Row(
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
                                child: Text(isBooked ? 'Route Booked' : 'Select This Route'),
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
                                child: const Text('Cancel Shipment'),
                              ),
                            ),
                          ],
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