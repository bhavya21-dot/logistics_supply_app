import 'package:flutter/material.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'dart:math';

class RouteSelectionScreen extends StatefulWidget {
  final Shipment shipment;

  const RouteSelectionScreen({super.key, required this.shipment});

  @override
  State<RouteSelectionScreen> createState() => _RouteSelectionScreenState();
}

class _RouteSelectionScreenState extends State<RouteSelectionScreen> {
  late final DataService _dataService;
  late Shipment _currentShipment;

  GoogleMapController? mapController;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};

  bool _mapDrawnOnce = false;
  String? _lastDrawnRouteHash;

  @override
  void initState() {
    super.initState();
    _dataService = DataService(appId: DefaultFirebaseOptions.currentPlatform.appId);
    _currentShipment = widget.shipment;

    _dataService.getShipmentStreamWithUserId(widget.shipment.userId, widget.shipment.id!).listen((snapshot) {
      if (snapshot.exists) {
        final updatedShipment = Shipment.fromFirestore(snapshot);

        final newRouteHash = updatedShipment.routeSegments.map((s) => s.toMap().toString()).join('|');

        if (newRouteHash != _lastDrawnRouteHash) {
          setState(() {
            _currentShipment = updatedShipment;
            _mapDrawnOnce = false;
            _lastDrawnRouteHash = newRouteHash;
          });
        }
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

  Future<void> _selectRoute() async {
    if (_currentShipment.id == null) {
      _showMessage('Cannot book shipment: Shipment ID is missing.', isError: true);
      return;
    }
    if (_currentShipment.status == 'booked') {
      _showMessage('This shipment is already booked!', isError: true);
      return;
    }

    final updatedShipment = _currentShipment.copyWith(
      status: 'booked',
      updatedAt: DateTime.now(),
    );
    try {
      await _dataService.updateShipment(updatedShipment);
      _showMessage('Shipment booked successfully!');
      Navigator.of(context).pop();
    } catch (e) {
      debugPrint('Error booking shipment: $e');
      _showMessage('Failed to book shipment: $e', isError: true);
    }
  }

  Future<void> _cancelShipment() async {
    if (_currentShipment.id == null) {
      _showMessage('Cannot cancel shipment: Shipment ID is missing.', isError: true);
      return;
    }

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Cancellation'),
          content: const Text('Are you sure you want to cancel this shipment? This action cannot be undone.'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('No'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Yes'),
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
        Navigator.of(context).pop();
      } catch (e) {
        debugPrint('Error cancelling shipment: $e');
        _showMessage('Failed to cancel shipment: $e', isError: true);
      }
    }
  }

  void _updateMapWithRoute() {
    if (mapController == null || _mapDrawnOnce) {
      return;
    }

    _markers.clear();
    _polylines.clear();

    if (_currentShipment.routeSegments.isEmpty) {
      debugPrint('No route segments to display on map.');
      setState(() {
        _mapDrawnOnce = true;
        _lastDrawnRouteHash = null;
      });
      return;
    }

    final firstSegment = _currentShipment.routeSegments.first;
    final lastSegment = _currentShipment.routeSegments.last;

    final originLat = firstSegment.startLocation['latitude'] as double?;
    final originLng = firstSegment.startLocation['longitude'] as double?;
    final destinationLat = lastSegment.endLocation['latitude'] as double?;
    final destinationLng = lastSegment.endLocation['longitude'] as double?;

    if (originLat == null || originLng == null || destinationLat == null || destinationLng == null) {
      debugPrint('Missing origin or destination coordinates for map. Cannot draw map.');
      setState(() {
        _mapDrawnOnce = true;
      });
      return;
    }

    final LatLng originLatLng = LatLng(originLat, originLng);
    final LatLng destinationLatLng = LatLng(destinationLat, destinationLng);

    _markers.add(
      Marker(
        markerId: const MarkerId('origin'),
        position: originLatLng,
        infoWindow: InfoWindow(title: 'Origin: ${_currentShipment.originCountryName}'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
      ),
    );

    _markers.add(
      Marker(
        markerId: const MarkerId('destination'),
        position: destinationLatLng,
        infoWindow: InfoWindow(title: 'Destination: ${_currentShipment.destinationCountryName}'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      ),
    );

    // Draw polylines for each segment
    final List<LatLng> allPolylineCoordinates = [];
    for (var segment in _currentShipment.routeSegments) {
      if (segment.routeDescription.isNotEmpty) {
        // Correctly handle both the new 'straight_line_polyline' and the encoded polyline
        if (segment.routeDescription == 'straight_line_polyline') {
          allPolylineCoordinates.add(LatLng(segment.startLocation['latitude']!, segment.startLocation['longitude']!));
          allPolylineCoordinates.add(LatLng(segment.endLocation['latitude']!, segment.endLocation['longitude']!));
        } else {
          // Assuming the string is an encoded polyline from the Google Routes API
          PolylinePoints polylinePoints = PolylinePoints();
          List<PointLatLng> decodedPoints = polylinePoints.decodePolyline(segment.routeDescription);
          for (var point in decodedPoints) {
            allPolylineCoordinates.add(LatLng(point.latitude, point.longitude));
          }
        }
      }
    }

    if (allPolylineCoordinates.isNotEmpty) {
      _polylines.add(
        Polyline(
          polylineId: const PolylineId('route'),
          points: allPolylineCoordinates,
          color: Theme.of(context).primaryColor,
          width: 5,
        ),
      );
    }
    
    if (mapController != null) {
      mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(
              min(originLat, destinationLat),
              min(originLng, destinationLng),
            ),
            northeast: LatLng(
              max(originLat, destinationLat),
              max(originLng, destinationLng),
            ),
          ),
          100.0,
        ),
      );
    }

    setState(() {
      _mapDrawnOnce = true;
      _lastDrawnRouteHash = _currentShipment.routeSegments.map((s) => s.toMap().toString()).join('|');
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
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            debugPrint('Error loading shipment details: ${snapshot.error}');
            return Center(
              child: Text(
                'Error loading shipment details: ${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Shipment not found.'));
          }

          _currentShipment = Shipment.fromFirestore(snapshot.data!);
          final routeSegments = _currentShipment.routeSegments;
          
          double totalDistance = 0.0;
          Duration totalDuration = Duration.zero;
          final List<String> modesOfTransport = [];

          for (var segment in routeSegments) {
            totalDistance += segment.distance;
            totalDuration += segment.estimatedDeliveryTime.difference(_currentShipment.createdAt);
            modesOfTransport.add(segment.modeOfTransport);
          }
          
          final String modesSummary = modesOfTransport.join(' -> ');

          final bool isBooked = _currentShipment.status == 'booked';
          final bool isCancelled = _currentShipment.status == 'cancelled';
          final bool canSelectRoute = !isBooked && !isCancelled && routeSegments.isNotEmpty;
          final bool canCancel = isBooked &&
              _currentShipment.createdAt.add(const Duration(hours: 2)).isAfter(DateTime.now());

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mapController != null && !_mapDrawnOnce && routeSegments.isNotEmpty) {
              _updateMapWithRoute();
            }
          });

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  margin: const EdgeInsets.only(bottom: 20),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Shipment ID: ${_currentShipment.id}',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text('Origin: ${_currentShipment.originCountryName}'),
                        Text('Destination: ${_currentShipment.destinationCountryName}'),
                        Text('Volume: ${_currentShipment.volumeCubicMeters} m³'),
                        Text('Status: ${_currentShipment.status}'),
                        const SizedBox(height: 10),
                        Text('Created At: ${_currentShipment.createdAt.toLocal().toIso8601String().split('T')[0]}'),
                      ],
                    ),
                  ),
                ),

                if (routeSegments.isNotEmpty) ...[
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
                        initialCameraPosition: CameraPosition(
                          target: LatLng(
                            _currentShipment.origin['latitude'] ?? 0,
                            _currentShipment.origin['longitude'] ?? 0,
                          ),
                          zoom: 2,
                        ),
                        onMapCreated: (controller) {
                          mapController = controller;
                          if (!_mapDrawnOnce && routeSegments.isNotEmpty) {
                            _updateMapWithRoute();
                          }
                        },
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
                          Text(
                            'Route Details',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).primaryColor,
                                ),
                          ),
                          const Divider(height: 20, thickness: 1),
                          _buildInfoRow(
                            context,
                            Icons.local_shipping,
                            'Modes:',
                            modesSummary,
                          ),
                          _buildInfoRow(
                            context,
                            Icons.map,
                            'Total Distance:',
                            _formatDistance(totalDistance),
                          ),
                          _buildInfoRow(
                            context,
                            Icons.timer,
                            'Total Duration:',
                            _formatDuration(totalDuration),
                          ),
                          const SizedBox(height: 15),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: canSelectRoute ? _selectRoute : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Theme.of(context).colorScheme.secondary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    elevation: 3,
                                  ),
                                  child: Text(
                                    isBooked ? 'Route Booked' : (isCancelled ? 'Shipment Cancelled' : 'Select This Route'),
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: canCancel ? _cancelShipment : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red.shade700,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    elevation: 3,
                                  ),
                                  child: const Text('Cancel Shipment', style: TextStyle(fontSize: 16)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                ] else
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.route_outlined,
                          size: 100,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Generating route options...',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'The backend (Cloud Function) is processing your request.',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        const CircularProgressIndicator(),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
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
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}
