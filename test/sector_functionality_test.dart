// test/sector_functionality_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:logistics_supply_app/utils/indian_metro_sectors.dart';

void main() {
  group('Indian Metro Sectors', () {
    test('should return metro cities', () {
      final cities = IndianMetroSectors.getMetroCities();
      expect(cities, isNotEmpty);
      expect(cities, contains('Delhi'));
      expect(cities, contains('Mumbai'));
      expect(cities, contains('Bengaluru'));
    });

    test('should return sectors for Delhi', () {
      final sectors = IndianMetroSectors.getSectorsForCity('Delhi');
      expect(sectors, isNotEmpty);
      expect(sectors, contains('Noida'));
      expect(sectors, contains('Rohini'));
      expect(sectors, contains('Gurgaon'));
    });

    test('should return sectors for Mumbai', () {
      final sectors = IndianMetroSectors.getSectorsForCity('Mumbai');
      expect(sectors, isNotEmpty);
      expect(sectors, contains('Andheri'));
      expect(sectors, contains('Bandra'));
      expect(sectors, contains('Thane'));
    });

    test('should check if city has sectors', () {
      expect(IndianMetroSectors.hasSectors('Delhi'), isTrue);
      expect(IndianMetroSectors.hasSectors('Mumbai'), isTrue);
      expect(IndianMetroSectors.hasSectors('NonExistentCity'), isFalse);
    });

    test('should format address correctly', () {
      expect(
        IndianMetroSectors.getFormattedAddress('Delhi', 'Noida'),
        equals('Noida, Delhi, India'),
      );
      expect(
        IndianMetroSectors.getFormattedAddress('Mumbai', null),
        equals('Mumbai, India'),
      );
    });

    test('should parse formatted address', () {
      final result1 = IndianMetroSectors.parseFormattedAddress('Noida, Delhi, India');
      expect(result1['city'], equals('Delhi'));
      expect(result1['sector'], equals('Noida'));

      final result2 = IndianMetroSectors.parseFormattedAddress('Mumbai, India');
      expect(result2['city'], equals('Mumbai'));
      expect(result2['sector'], isNull);
    });

    test('should search sectors within city', () {
      final results = IndianMetroSectors.searchSectorsInCity('Delhi', 'noi');
      expect(results, contains('Noida'));
    });

    test('should find city for sector', () {
      expect(IndianMetroSectors.getCityForSector('Noida'), equals('Delhi'));
      expect(IndianMetroSectors.getCityForSector('Andheri'), equals('Mumbai'));
    });
  });
}