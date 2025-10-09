// lib/utils/currency_formatter.dart
class CurrencyFormatter {
  /// Formats cost based on shipment scope
  /// India Metros: ₹ (Indian Rupees)
  /// Global: $ (US Dollars)
  static String formatCost(double cost, String shipmentScope) {
    if (shipmentScope == 'India Metros') {
      return '₹${cost.toStringAsFixed(0)}'; // No decimals for rupees
    } else {
      return '\$${cost.toStringAsFixed(2)}'; // 2 decimals for USD
    }
  }
  
  /// Gets the currency symbol based on shipment scope
  static String getCurrencySymbol(String shipmentScope) {
    return shipmentScope == 'India Metros' ? '₹' : '\$';
  }
  
  /// Gets the currency name based on shipment scope
  static String getCurrencyName(String shipmentScope) {
    return shipmentScope == 'India Metros' ? 'Indian Rupees' : 'US Dollars';
  }
}