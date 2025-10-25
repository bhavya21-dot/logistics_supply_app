// lib/screens/analytics_dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:logistics_supply_app/services/auth_service.dart';
import 'package:logistics_supply_app/services/data_service.dart';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/services/theme_provider.dart';
import 'package:provider/provider.dart';

class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  State<AnalyticsDashboardScreen> createState() => _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen> {
  final AuthService _authService = AuthService();
  late final DataService _dataService;
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();

  // Color scheme matching the app's design
  static const Color primaryDark = Color(0xFF37474F);
  static const Color secondaryDark = Color(0xFF546E7A);
  static const Color lightGray = Color(0xFFF5F5F5);
  static const Color darkGray = Color(0xFF2C2C2C);
  static const Color mediumGray = Color(0xFF6B6B6B);
  static const Color successGreen = Color(0xFF4CAF50);
  static const Color errorRed = Color(0xFFF44336);
  static const Color infoBlue = Color(0xFF2196F3);

  @override
  void initState() {
    super.initState();
    _dataService = DataService(appId: DefaultFirebaseOptions.currentPlatform.appId);
  }

  void _updateDateRange(String period) {
    final now = DateTime.now();
    
    switch (period) {
      case '7d':
        _startDate = now.subtract(const Duration(days: 7));
        _endDate = now;
        break;
      case '30d':
        _startDate = now.subtract(const Duration(days: 30));
        _endDate = now;
        break;
      case '90d':
        _startDate = now.subtract(const Duration(days: 90));
        _endDate = now;
        break;
      case '1y':
        _startDate = now.subtract(const Duration(days: 365));
        _endDate = now;
        break;
      default:
        _startDate = now.subtract(const Duration(days: 30));
        _endDate = now;
    }
    setState(() {
      // Update the selected period
    });
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primaryDark, secondaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: primaryDark.withValues(alpha: 0.2),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Analytics',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Shipment Performance Metrics',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          // Back button
          Tooltip(
            message: 'Back to Dashboard',
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateRangeSelector(bool isDarkMode) {
    final bgColor = isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDarkMode ? Colors.white : darkGray;
    
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDarkMode ? 0.3 : 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Date Range',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_startDate.month}/${_startDate.day}/${_startDate.year} - ${_endDate.month}/${_endDate.day}/${_endDate.year}',
                  style: TextStyle(
                    fontSize: 14,
                    color: mediumGray,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.calendar_today, color: primaryDark),
                onSelected: _updateDateRange,
                itemBuilder: (context) => [
                  const PopupMenuItem(value: '7d', child: Text('Last 7 Days')),
                  const PopupMenuItem(value: '30d', child: Text('Last 30 Days')),
                  const PopupMenuItem(value: '90d', child: Text('Last 90 Days')),
                  const PopupMenuItem(value: '1y', child: Text('Last Year')),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShipmentOverview(String userId, bool isDarkMode) {
    return StreamBuilder<List<Shipment>>(
      stream: _dataService.getUserShipments(userId, startDate: _startDate, endDate: _endDate),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final shipments = snapshot.data ?? [];
        
        // Calculate metrics
        final totalShipments = shipments.length;
        final completedShipments = shipments.where((s) => s.status == 'booked').length;
        final cancelledShipments = shipments.where((s) => s.status == 'cancelled').length;
        
        // Calculate completion rate
        final completionRate = totalShipments > 0 ? (completedShipments / totalShipments) * 100 : 0;
        
        // Calculate average volume
        double totalVolume = 0;
        for (var shipment in shipments) {
          totalVolume += shipment.volumeCubicMeters;
        }
        final avgVolume = totalShipments > 0 ? totalVolume / totalShipments : 0;
        
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      title: 'Total Shipments',
                      value: totalShipments.toString(),
                      subtitle: 'In selected period',
                      color: primaryDark,
                      isDarkMode: isDarkMode,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildMetricCard(
                      title: 'Completion Rate',
                      value: '${completionRate.toStringAsFixed(1)}%',
                      subtitle: 'Successful deliveries',
                      color: successGreen,
                      isDarkMode: isDarkMode,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      title: 'Avg. Volume',
                      value: '${avgVolume.toStringAsFixed(1)} m³',
                      subtitle: 'Per shipment',
                      color: infoBlue,
                      isDarkMode: isDarkMode,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildMetricCard(
                      title: 'Cancelled',
                      value: cancelledShipments.toString(),
                      subtitle: 'Failed deliveries',
                      color: errorRed,
                      isDarkMode: isDarkMode,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required Color color,
    required bool isDarkMode,
  }) {
    final bgColor = isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;
    final bgGradientEnd = isDarkMode ? const Color(0xFF2A2A2A) : Colors.grey.shade50;
    
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [bgColor, bgGradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDarkMode ? 0.3 : 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: mediumGray,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: mediumGray,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShipmentStatusChart(String userId, bool isDarkMode) {
    return StreamBuilder<List<Shipment>>(
      stream: _dataService.getUserShipments(userId, startDate: _startDate, endDate: _endDate),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final shipments = snapshot.data ?? [];
        
        // Group shipments by status
        final statusCounts = <String, int>{};
        for (var shipment in shipments) {
          statusCounts[shipment.status] = (statusCounts[shipment.status] ?? 0) + 1;
        }
        
        // Calculate percentages
        final total = shipments.length;
        final pending = statusCounts['pending_options'] ?? 0;
        final routeFound = statusCounts['route_found'] ?? 0;
        final booked = statusCounts['booked'] ?? 0;
        final cancelled = statusCounts['cancelled'] ?? 0;
        
        return Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDarkMode ? 0.3 : 0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: primaryDark.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.pie_chart, color: primaryDark),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Shipment Status Distribution',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: primaryDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // Chart visualization
              _buildStatusChart(
                pending: pending,
                routeFound: routeFound,
                booked: booked,
                cancelled: cancelled,
                total: total,
                isDarkMode: isDarkMode,
              ),
              const SizedBox(height: 20),
              // Legend
              _buildStatusLegend(isDarkMode),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusChart({
    required int pending,
    required int routeFound,
    required int booked,
    required int cancelled,
    required int total,
    required bool isDarkMode,
  }) {
    if (total == 0) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: Text(
          'No data available',
          style: TextStyle(
            color: isDarkMode ? Colors.grey.shade400 : mediumGray,
            fontSize: 16,
          ),
        ),
      );
    }
    
    // Calculate percentages
    final pendingPercent = total > 0 ? (pending / total) * 100 : 0;
    final routeFoundPercent = total > 0 ? (routeFound / total) * 100 : 0;
    final bookedPercent = total > 0 ? (booked / total) * 100 : 0;
    final cancelledPercent = total > 0 ? (cancelled / total) * 100 : 0;
    
    return Column(
      children: [
        // Bar chart
        Container(
          height: 40,
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF2A2A2A) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              if (pending > 0)
                Expanded(
                  flex: pending,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(20),
                        bottomLeft: Radius.circular(20),
                      ),
                    ),
                  ),
                ),
              if (routeFound > 0)
                Expanded(
                  flex: routeFound,
                  child: Container(
                    color: infoBlue,
                  ),
                ),
              if (booked > 0)
                Expanded(
                  flex: booked,
                  child: Container(
                    color: successGreen,
                  ),
                ),
              if (cancelled > 0)
                Expanded(
                  flex: cancelled,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: errorRed,
                      borderRadius: BorderRadius.only(
                        topRight: Radius.circular(20),
                        bottomRight: Radius.circular(20),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        // Percentage labels
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (pending > 0)
              Text(
                '${pendingPercent.toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.orange,
                ),
              ),
            if (routeFound > 0)
              Text(
                '${routeFoundPercent.toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: infoBlue,
                ),
              ),
            if (booked > 0)
              Text(
                '${bookedPercent.toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: successGreen,
                ),
              ),
            if (cancelled > 0)
              Text(
                '${cancelledPercent.toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: errorRed,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusLegend(bool isDarkMode) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildLegendItem('Pending', Colors.orange, isDarkMode),
            _buildLegendItem('Route Found', infoBlue, isDarkMode),
            _buildLegendItem('Booked', successGreen, isDarkMode),
            _buildLegendItem('Cancelled', errorRed, isDarkMode),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color, bool isDarkMode) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isDarkMode ? Colors.white : darkGray,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildTransportModeChart(String userId, bool isDarkMode) {
    return StreamBuilder<List<Shipment>>(
      stream: _dataService.getUserShipments(userId, startDate: _startDate, endDate: _endDate),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final shipments = snapshot.data ?? [];
        
        // Group by transport mode
        final modeCounts = <String, int>{};
        for (var shipment in shipments) {
          for (var segment in shipment.routeSegments) {
            modeCounts[segment.modeOfTransport] = (modeCounts[segment.modeOfTransport] ?? 0) + 1;
          }
        }
        
        // Sort by count
        final sortedModes = modeCounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDarkMode ? 0.3 : 0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: primaryDark.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.local_shipping, color: primaryDark),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Transport Mode Usage',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: primaryDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (sortedModes.isEmpty)
                Container(
                  height: 100,
                  alignment: Alignment.center,
                  child: Text(
                    'No data available',
                    style: TextStyle(
                      color: isDarkMode ? Colors.grey.shade400 : mediumGray,
                      fontSize: 16,
                    ),
                  ),
                )
              else
                ...sortedModes.asMap().entries.map((entry) {
                  final index = entry.key;
                  final mode = entry.value.key;
                  final count = entry.value.value;
                  final percentage = shipments.isNotEmpty ? (count / shipments.length) * 100 : 0;
                  
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              mode,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: isDarkMode ? Colors.white : darkGray,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Stack(
                              children: [
                                Container(
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: isDarkMode ? const Color(0xFF2A2A2A) : Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                Container(
                                  height: 8,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: _getModeColor(mode),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  transform: Matrix4.diagonal3Values(percentage / 100, 1, 1),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Text(
                              '${percentage.toStringAsFixed(1)}%',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isDarkMode ? Colors.white : darkGray,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (index < sortedModes.length - 1)
                        const SizedBox(height: 15),
                    ],
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  Color _getModeColor(String mode) {
    switch (mode.toLowerCase()) {
      case 'road':
        return Colors.orange;
      case 'flight':
        return infoBlue;
      case 'train':
        return Colors.green;
      case 'seaway':
        return Colors.blue;
      default:
        return primaryDark;
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = _authService.getCurrentUserId();
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final scaffoldBgColor = isDarkMode ? const Color(0xFF121212) : lightGray;

    if (userId == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: scaffoldBgColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              _buildDateRangeSelector(isDarkMode),
              _buildShipmentOverview(userId, isDarkMode),
              const SizedBox(height: 25),
              _buildShipmentStatusChart(userId, isDarkMode),
              const SizedBox(height: 25),
              _buildTransportModeChart(userId, isDarkMode),
              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
    );
  }
}