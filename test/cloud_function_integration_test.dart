// test/cloud_function_integration_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:logistics_supply_app/models/route_segment.dart';
import 'package:logistics_supply_app/utils/indian_metro_sectors.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() {
  group('Cloud Function Integration - Enhanced Addressing', () {
    test('should handle enhanced route segment data from cloud function', () {
      // Simulate data that would come from the enhanced cloud function
      final Map<String, dynamic> enhancedSegmentData = {
        'startCountryName': 'Noida, Delhi',
        'endCountryName': 'Andheri, Mumbai',
        'providerName': 'Google Routes API (Road)',
        'providerId': 'auto_generated',
        'routeDescription': 'sample_polyline_data',
        'estimatedCost': 450.0,
        'estimatedTurns': 12,
        'estimatedDeliveryTime': Timestamp.fromDate(DateTime.now().add(const Duration(hours: 8))),
        'modeOfTransport': 'Road',
        'startLocation': {'latitude': 28.5355, 'longitude': 77.3910},
        'endLocation': {'latitude': 19.1196, 'longitude': 72.8464},
        'distance': 1200000.0,
        // Enhanced fields from cloud function
        'startCity': 'Delhi',
        'startSector': 'Noida',
        'endCity': 'Mumbai',
        'endSector': 'Andheri',
        'formattedStartAddress': 'Noida, Delhi, India',
        'formattedEndAddress': 'Andheri, Mumbai, India',
      };

      // Test RouteSegment creation with enhanced data
      final segment = RouteSegment.fromFirestore(enhancedSegmentData);

      expect(segment.startCity, equals('Delhi'));
      expect(segment.startSector, equals('Noida'));
      expect(segment.endCity, equals('Mumbai'));
      expect(segment.endSector, equals('Andheri'));
      expect(segment.formattedStartAddress, equals('Noida, Delhi, India'));
      expect(segment.formattedEndAddress, equals('Andheri, Mumbai, India'));
    });

    test('should handle fallback for segments without enhanced data', () {
      // Simulate legacy data without enhanced fields
      final Map<String, dynamic> legacySegmentData = {
        'startCountryName': 'Delhi',
        'endCountryName': 'Mumbai',
        'providerName': 'Simulated Provider',
        'providerId': 'auto_generated',
        'routeDescription': 'straight_line_polyline',
        'estimatedCost': 1200.0,
        'estimatedTurns': 0,
        'estimatedDeliveryTime': Timestamp.fromDate(DateTime.now().add(const Duration(days: 1))),
        'modeOfTransport': 'Flight',
        'startLocation': {'latitude': 28.6139, 'longitude': 77.2090},
        'endLocation': {'latitude': 19.0760, 'longitude': 72.8777},
        'distance': 1150000.0,
      };

      final segment = RouteSegment.fromFirestore(legacySegmentData);

      expect(segment.startCity, isNull);
      expect(segment.startSector, isNull);
      expect(segment.endCity, isNull);
      expect(segment.endSector, isNull);
      expect(segment.startCountryName, equals('Delhi'));
      expect(segment.endCountryName, equals('Mumbai'));
    });

    test('should convert enhanced segment back to map correctly', () {
      final segment = RouteSegment(
        startCountryName: 'Gurgaon, Delhi',
        endCountryName: 'Whitefield, Bengaluru',
        providerName: 'Enhanced Provider',
        providerId: 'enhanced_001',
        routeDescription: 'complex_route_polyline',
        estimatedCost: 800.0,
        estimatedTurns: 8,
        estimatedDeliveryTime: DateTime.now().add(const Duration(hours: 12)),
        modeOfTransport: 'Train',
        startLocation: const {'latitude': 28.4595, 'longitude': 77.0266},
        endLocation: const {'latitude': 12.9698, 'longitude': 77.7500},
        distance: 2100000.0,
        startCity: 'Delhi',
        startSector: 'Gurgaon',
        endCity: 'Bengaluru',
        endSector: 'Whitefield',
        formattedStartAddress: 'Gurgaon, Delhi, India',
        formattedEndAddress: 'Whitefield, Bengaluru, India',
      );

      final map = segment.toMap();

      expect(map['startCity'], equals('Delhi'));
      expect(map['startSector'], equals('Gurgaon'));
      expect(map['endCity'], equals('Bengaluru'));
      expect(map['endSector'], equals('Whitefield'));
      expect(map['formattedStartAddress'], equals('Gurgaon, Delhi, India'));
      expect(map['formattedEndAddress'], equals('Whitefield, Bengaluru, India'));
    });

    test('should validate address parsing for cloud function compatibility', () {
      // Test addresses that the cloud function would process
      final testCases = [
        {
          'input': 'Noida, Delhi, India',
          'expectedCity': 'Delhi',
          'expectedSector': 'Noida',
        },
        {
          'input': 'Mumbai, India',
          'expectedCity': 'Mumbai',
          'expectedSector': null,
        },
        {
          'input': 'Whitefield, Bengaluru, India',
          'expectedCity': 'Bengaluru',
          'expectedSector': 'Whitefield',
        },
      ];

      for (final testCase in testCases) {
        final parsed = IndianMetroSectors.parseFormattedAddress(testCase['input'] as String);
        expect(parsed['city'], equals(testCase['expectedCity']));
        expect(parsed['sector'], equals(testCase['expectedSector']));
      }
    });

    test('should format addresses for cloud function processing', () {
      // Test address formatting that matches cloud function expectations
      expect(
        IndianMetroSectors.getFormattedAddress('Delhi', 'Noida'),
        equals('Noida, Delhi, India'),
      );
      
      expect(
        IndianMetroSectors.getFormattedAddress('Mumbai', null),
        equals('Mumbai, India'),
      );
      
      expect(
        IndianMetroSectors.getFormattedAddress('Bengaluru', 'Electronic City'),
        equals('Electronic City, Bengaluru, India'),
      );
    });
  });
}