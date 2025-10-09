// test/landmark_functionality_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:logistics_supply_app/utils/indian_metro_sectors.dart';

void main() {
  group('Enhanced Landmark Functionality Tests', () {
    test('should have 5-6 landmarks per sector for Mumbai', () {
      final andheriLandmarks = IndianMetroSectors.getLandmarksForSector('Mumbai', 'Andheri');
      expect(andheriLandmarks.length, greaterThanOrEqualTo(5));
      expect(andheriLandmarks.length, lessThanOrEqualTo(6));
      expect(andheriLandmarks, contains('SEEPZ'));
      expect(andheriLandmarks, contains('Andheri Metro Station'));
      
      final bandraLandmarks = IndianMetroSectors.getLandmarksForSector('Mumbai', 'Bandra');
      expect(bandraLandmarks.length, greaterThanOrEqualTo(5));
      expect(bandraLandmarks, contains('Bandra Railway Station'));
      expect(bandraLandmarks, contains('Elco Market'));
    });

    test('should have 5-6 landmarks per sector for Delhi', () {
      final cpLandmarks = IndianMetroSectors.getLandmarksForSector('Delhi', 'Connaught Place');
      expect(cpLandmarks.length, greaterThanOrEqualTo(5));
      expect(cpLandmarks, contains('Rajiv Chowk Metro'));
      expect(cpLandmarks, contains('Agrasen ki Baoli'));
      
      final noidaLandmarks = IndianMetroSectors.getLandmarksForSector('Delhi', 'Noida');
      expect(noidaLandmarks.length, greaterThanOrEqualTo(5));
      expect(noidaLandmarks, contains('Botanical Garden Metro'));
      expect(noidaLandmarks, contains('Great India Place'));
    });

    test('should search landmarks within a sector', () {
      final searchResults = IndianMetroSectors.searchLandmarksInSector('Mumbai', 'Andheri', 'metro');
      expect(searchResults, isNotEmpty);
      expect(searchResults, contains('Andheri Metro Station'));
      expect(searchResults, contains('DN Nagar Metro Station'));
    });

    test('should get all landmarks for a city', () {
      final allMumbaiLandmarks = IndianMetroSectors.getAllLandmarksForCity('Mumbai');
      expect(allMumbaiLandmarks.length, greaterThan(50)); // Should have many landmarks across all sectors
      expect(allMumbaiLandmarks, contains('SEEPZ'));
      expect(allMumbaiLandmarks, contains('Gateway of India'));
      expect(allMumbaiLandmarks, contains('IIT Bombay'));
      
      // Should not have duplicates
      final uniqueLandmarks = allMumbaiLandmarks.toSet();
      expect(allMumbaiLandmarks.length, equals(uniqueLandmarks.length));
    });

    test('should handle empty search queries gracefully', () {
      final emptySearch = IndianMetroSectors.searchLandmarksInSector('Mumbai', 'Andheri', '');
      expect(emptySearch.length, greaterThan(0));
      
      final noResultsSearch = IndianMetroSectors.searchLandmarksInSector('Mumbai', 'Andheri', 'nonexistent');
      expect(noResultsSearch, isEmpty);
    });

    test('should validate enhanced landmark data structure', () {
      final cities = IndianMetroSectors.getMetroCities();
      
      for (final city in cities.take(3)) { // Test first 3 cities
        final sectors = IndianMetroSectors.getSectorsForCity(city);
        
        for (final sector in sectors.take(5)) { // Test first 5 sectors per city
          final landmarks = IndianMetroSectors.getLandmarksForSector(city, sector);
          final description = IndianMetroSectors.getDescriptionForSector(city, sector);
          
          // Each sector should have landmarks and a description
          expect(landmarks, isNotEmpty, reason: 'Sector $sector in $city should have landmarks');
          expect(description, isNotEmpty, reason: 'Sector $sector in $city should have description');
          expect(description, isNot('No description available'), reason: 'Sector $sector in $city should have proper description');
        }
      }
    });
  });
}