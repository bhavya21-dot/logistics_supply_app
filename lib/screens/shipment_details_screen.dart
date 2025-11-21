// lib/screens/shipment_details_screen.dart
import 'package:flutter/material.dart';
import 'package:logistics_supply_app/models/shipment.dart';
import 'package:logistics_supply_app/utils/currency_formatter.dart';
import 'package:intl/intl.dart';
import 'package:logistics_supply_app/screens/dedicated_tracking_screen.dart';

class ShipmentDetailsScreen extends StatelessWidget {
  final Shipment shipment;

  const ShipmentDetailsScreen({super.key, required this.shipment});

  static const Color primaryDark = Color(0xFF37474F);
  static const Color secondaryDark = Color(0xFF546E7A);
  static const Color lightGray = Color(0xFFF5F5F5);
  static const Color darkGray = Color(0xFF2C2C2C);
  static const Color mediumGray = Color(0xFF6B6B6B);
  static const Color successGreen = Color(0xFF4CAF50);
  static const Color warningOrange = Color(0xFFFF9800);
  static const Color errorRed = Color(0xFFF44336);

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDarkMode ? const Color(0xFF121212) : lightGray;
    final cardColor = isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDarkMode ? Colors.white : darkGray;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text('Shipment #${shipment.id?.substring(0, 8) ?? "Unknown"}'),
        actions: [
          Tooltip(
            message: 'Share shipment',
            child: IconButton(
              icon: const Icon(Icons.share),
              onPressed: () {},
            ),
          ),
          Tooltip(
            message: 'More options',
            child: IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: () => _showMoreOptions(context),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusCard(cardColor, textColor),
            const SizedBox(height: 16),
            _buildRouteCard(cardColor, textColor),
            const SizedBox(height: 16),
            _buildPricingCard(cardColor, textColor),
            const SizedBox(height: 16),
            _buildLiveTrackingButton(context, cardColor, textColor),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard(Color cardColor, Color textColor) {
    final statusInfo = _getStatusInfo(shipment.status);
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: statusInfo['color'].withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              statusInfo['icon'],
              color: statusInfo['color'],
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusInfo['title'],
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  statusInfo['subtitle'],
                  style: TextStyle(
                    fontSize: 13,
                    color: textColor.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteCard(Color cardColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
              const Icon(Icons.route, color: primaryDark, size: 24),
              const SizedBox(width: 8),
              Text(
                'Route Information',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildRoutePoint(
            title: 'Origin',
            location: shipment.originCountryName,
            color: successGreen,
            textColor: textColor,
          ),
          _buildRouteLine(textColor),
          _buildRoutePoint(
            title: 'Destination',
            location: shipment.destinationCountryName,
            color: errorRed,
            textColor: textColor,
          ),
        ],
      ),
    );
  }

  Widget _buildRoutePoint({
    required String title,
    required String location,
    required Color color,
    required Color textColor,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.location_on, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: textColor.withOpacity(0.6),
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                location,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRouteLine(Color textColor) {
    return Padding(
      padding: const EdgeInsets.only(left: 18, top: 8, bottom: 8),
      child: Column(
        children: List.generate(
          3,
          (index) => Container(
            margin: const EdgeInsets.only(bottom: 4),
            width: 2,
            height: 8,
            decoration: BoxDecoration(
              color: textColor.withOpacity(0.3),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPricingCard(Color cardColor, Color textColor) {
    // Calculate cost based on distance and volume
    final totalDistance = shipment.routeSegments.fold<double>(0, (sum, seg) => sum + (seg.distance ?? 0));
    final baseCost = (totalDistance / 1000) * shipment.volumeCubicMeters * 2.5; // Base calculation
    final baseFare = baseCost * 0.7;
    final taxes = baseCost * 0.15;
    final serviceFee = baseCost * 0.15;
    final totalCost = baseFare + taxes + serviceFee;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
              const Icon(Icons.receipt_long, color: primaryDark, size: 24),
              const SizedBox(width: 8),
              Text(
                'Cost Breakdown',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildPriceRow('Base Fare', baseFare, textColor),
          _buildPriceRow('Service Fee', serviceFee, textColor),
          _buildPriceRow('Taxes & Duties', taxes, textColor),
          const SizedBox(height: 12),
          Divider(color: textColor.withOpacity(0.1)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Amount',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              Text(
                CurrencyFormatter.formatCost(totalCost, shipment.shipmentScope),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: successGreen,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow(String label, double amount, Color textColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: textColor.withOpacity(0.7),
            ),
          ),
          Text(
            CurrencyFormatter.formatCost(amount, shipment.shipmentScope),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveTrackingButton(BuildContext context, Color cardColor, Color textColor) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: () {
          // Navigate to dedicated tracking screen
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DedicatedTrackingScreen(shipment: shipment),
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2196F3),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_on, color: Colors.white),
            SizedBox(width: 8),
            Text(
              'Live Tracking',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(width: 4),
            Icon(Icons.arrow_forward, size: 16, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Map<String, dynamic> _getStatusInfo(String status) {
    switch (status) {
      case 'booked':
        return {
          'title': 'Shipment Booked',
          'subtitle': 'Your shipment is confirmed and in transit',
          'icon': Icons.check_circle,
          'color': successGreen,
        };
      case 'route_found':
        return {
          'title': 'Route Found',
          'subtitle': 'Optimal route calculated. Ready to book',
          'icon': Icons.route,
          'color': const Color(0xFF2196F3),
        };
      case 'cancelled':
        return {
          'title': 'Cancelled',
          'subtitle': 'This shipment has been cancelled',
          'icon': Icons.cancel,
          'color': errorRed,
        };
      default:
        return {
          'title': 'Processing',
          'subtitle': 'Finding best route for your shipment',
          'icon': Icons.hourglass_empty,
          'color': warningOrange,
        };
    }
  }

  void _showMoreOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.print, color: primaryDark),
              title: const Text('Print Details'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.download, color: primaryDark),
              title: const Text('Download Invoice'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.star_outline, color: primaryDark),
              title: const Text('Rate Service'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
