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
import 'dart:async';
import 'package:logistics_supply_app/screens/dedicated_tracking_screen.dart';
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

  Future<void> _updateRoutePreference(String newPreference) async {
    if (_selectedRoutePreference == newPreference) return;
    
    debugPrint('Updating route preference from $_selectedRoutePreference to $newPreference');
    
    // CRITICAL FIX: Update state and trigger UI rebuild for route switching
    setState(() {
      _selectedRoutePreference = newPreference;
    });
    
    _lastDrawnRoutePreference = null; // Reset to allow redraw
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
        
        if (mounted) await _showSuccessDialog('Shipment booked successfully!');
        if (mounted) Navigator.of(context).pop();
      } catch (e) {
        debugPrint('Error booking shipment: $e');
        if (mounted) await _showErrorDialog('Failed to book shipment: $e');
      }
    }
  }

  Future<void> _cancelShipment() async {
    if (_currentShipment.id == null) {
      if (mounted) await _showErrorDialog('Cannot cancel shipment: Shipment ID is missing.');
      return;
    }

    // Check if within 2-hour cancellation window
    if (_currentShipment.updatedAt == null) {
      if (mounted) await _showErrorDialog('Cannot determine booking time. Please contact support.');
      return;
    }

    final hoursSinceBooking = DateTime.now().difference(_currentShipment.updatedAt!).inHours;
    if (hoursSinceBooking >= 2) {
      if (mounted) await _showErrorDialog('Cancellation period has expired. You can only cancel within 2 hours of booking.');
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
        
        if (mounted) await _showSuccessDialog('Shipment cancelled successfully!');
        if (mounted) Navigator.of(context).pop();
      } catch (e) {
        debugPrint('Error cancelling shipment: $e');
        if (mounted) await _showErrorDialog('Failed to cancel shipment: $e');
      }
    }
  }
  
  // Map-related methods have been removed as the map is no longer displayed in this screen
  // Users can view the map in the dedicated tracking screen

  // Optimize segment points to reduce buffer usage
  List<LatLng> _getOptimizedSegmentPoints(RouteSegment segment) {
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
        // Decode polyline and optimize points to prevent buffer overflow
        List<PointLatLng> decodedPoints = PolylinePoints.decodePolyline(segment.routeDescription);
        
        // Aggressive point reduction to prevent buffer overflow
        // For very long routes, we need to be more aggressive
        final maxPoints = 30; // Maximum points per segment (reduced from 50)
        final minStep = 5; // Minimum step size
        
        // Calculate step size based on total points
        final step = (decodedPoints.length ~/ maxPoints).clamp(minStep, decodedPoints.length);
        
        final optimizedPoints = <PointLatLng>[];
        for (int i = 0; i < decodedPoints.length; i += step) {
          optimizedPoints.add(decodedPoints[i]);
          // Break early if we've reached our limit
          if (optimizedPoints.length >= maxPoints) break;
        }
        
        // Always add the last point for route completion
        if (decodedPoints.isNotEmpty && optimizedPoints.length < maxPoints) {
          if (optimizedPoints.isEmpty || !optimizedPoints.contains(decodedPoints.last)) {
            optimizedPoints.add(decodedPoints.last);
          }
        }
        
        for (var point in optimizedPoints) {
          points.add(LatLng(point.latitude, point.longitude));
        }
        
        debugPrint('Aggressively optimized ${optimizedPoints.length}/${decodedPoints.length} points for ${segment.startCountryName} -> ${segment.endCountryName}');
      } catch (e) {
        debugPrint('Failed to decode polyline, using straight line: $e');
        points.add(LatLng(startLat, startLng));
        points.add(LatLng(endLat, endLng));
      }
    }
    
    return points;
  }

  // Add patterns for different transport modes
  List<PatternItem> _getPatternForTransportMode(String mode) {
    switch (mode.toLowerCase()) {
      case 'flight':
        return [PatternItem.dash(10), PatternItem.gap(5)];
      case 'train':
        return [PatternItem.dot, PatternItem.gap(5)];
      case 'seaway':
        return [PatternItem.dash(15), PatternItem.gap(10)];
      default: // road
        return [PatternItem.dash(5), PatternItem.gap(3)];
    }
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

  // Map-related methods have been removed as the map is no longer displayed in this screen
  // Users can view the map in the dedicated tracking screen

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

  // Map-related methods have been removed as the map is no longer displayed in this screen
  // Users can view the map in the dedicated tracking screen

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
    debugPrint('Building RouteSelectionScreen');
    debugPrint('Shipment ID: ${widget.shipment.id}');
    debugPrint('Available routes: ${widget.shipment.availableRoutes != null}');
    if (widget.shipment.availableRoutes != null) {
      debugPrint('Shortest path segments: ${widget.shipment.availableRoutes!.shortestPath.length}');
      debugPrint('Safest path segments: ${widget.shipment.availableRoutes!.safestPath.length}');
    }
    
    final shipmentToRender = _currentShipment;
    final shortestPath = shipmentToRender.availableRoutes?.shortestPath ?? [];
    final safestPath = shipmentToRender.availableRoutes?.safestPath ?? [];
    
    debugPrint('Shortest path length: ${shortestPath.length}');
    debugPrint('Safest path length: ${safestPath.length}');
    
    // Calculate totals for shortest path
    final shortestPathCost = shortestPath.fold<double>(0, (sum, segment) => sum + segment.estimatedCost);
    final safestPathCost = safestPath.fold<double>(0, (sum, segment) => sum + segment.estimatedCost);
    
    debugPrint('Shortest path cost: $shortestPathCost');
    debugPrint('Safest path cost: $safestPathCost');
    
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
                
                // No need to draw route as map is no longer in this screen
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
          
          final shortestPathDuration = shortestPath.fold(Duration.zero, (sum, seg) => sum + (seg.estimatedDeliveryTime.isAfter(shipmentToRender.createdAt ?? DateTime.now()) ? seg.estimatedDeliveryTime.difference(shipmentToRender.createdAt ?? DateTime.now()) : Duration.zero));
          final safestPathDuration = safestPath.fold(Duration.zero, (sum, seg) => sum + (seg.estimatedDeliveryTime.isAfter(shipmentToRender.createdAt ?? DateTime.now()) ? seg.estimatedDeliveryTime.difference(shipmentToRender.createdAt ?? DateTime.now()) : Duration.zero));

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
                  'Route Visualization',
                  key: const ValueKey('map_title'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                ),
                const SizedBox(height: 10),
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        const Icon(Icons.map_outlined, size: 48, color: Colors.grey),
                        const SizedBox(height: 16),
                        const Text(
                          'Interactive Route Map',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'For detailed route visualization, please navigate to the tracking screen after booking your shipment.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            // Navigate to dedicated tracking screen
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DedicatedTrackingScreen(shipment: _currentShipment),
                              ),
                            );
                          },
                          child: const Text('View Route Map'),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () {
                            // Navigate to simple map test screen
                            Navigator.pushNamed(context, '/simple_map_test');
                          },
                          child: const Text('Test Simple Map'),
                        ),
                      ],
                    ),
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
