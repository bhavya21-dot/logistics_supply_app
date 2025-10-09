# Logistics Supply App - Indian Metro Cities Sectors Feature

## Overview

This update adds support for sector/region selection within Indian metropolitan cities. When users select "India Metros" as their shipment scope and choose a major Indian city as origin or destination, they can now select specific sectors, areas, or regions within that city for more precise location targeting.

## New Features

### 1. Hierarchical Location Selection
- **Primary Level**: Major Indian metropolitan cities (Mumbai, Delhi, Bengaluru, etc.)
- **Secondary Level**: Sectors/Areas within each city (Noida, Rohini, Andheri, etc.)

### 2. Dynamic UI Updates
- When a user selects an Indian metro city, an additional sector selection field appears
- The sector field is optional - users can proceed with just the city selection
- Real-time search and autocomplete for both cities and sectors

### 3. Enhanced Address Formatting
- Addresses are automatically formatted as "Sector, City, India"
- Geocoding works with the full formatted address for better accuracy
- Backward compatible with existing city-only selections

## Supported Cities and Sectors

### Delhi NCR
- **Sectors**: Connaught Place, Karol Bagh, Lajpat Nagar, Noida, Gurgaon, Faridabad, Ghaziabad, Greater Noida, Rohini, Dwarka, Vasant Kunj, Saket, Nehru Place, Pitampura, Janakpuri, and more...

### Mumbai
- **Sectors**: Andheri, Bandra, Borivali, Colaba, Dadar, Fort, Goregaon, Juhu, Kandivali, Lower Parel, Malad, Marine Drive, Mulund, Nariman Point, Powai, Santa Cruz, Thane, Versova, Vikhroli, Worli

### Bengaluru
- **Sectors**: Whitefield, Electronic City, Koramangala, Indiranagar, HSR Layout, BTM Layout, Jayanagar, Marathahalli, Sarjapur Road, Bannerghatta Road, Hebbal, Yelahanka, JP Nagar, and more...

### Other Cities
Similar sector definitions are available for:
- Kolkata
- Chennai  
- Hyderabad
- Pune
- Ahmedabad
- Jaipur
- Surat

## Technical Implementation

### New Files Added

1. **`lib/utils/indian_metro_sectors.dart`**
   - Central data store for all metro cities and their sectors
   - Utility methods for searching, formatting, and parsing addresses
   - Easy to extend with new cities and sectors

2. **`lib/widgets/location_selector_widget.dart`**
   - Reusable widget for hierarchical location selection
   - Handles both global countries and Indian metro cities with sectors
   - Dynamic UI that shows/hides sector selection based on city choice

3. **`test/sector_functionality_test.dart`**
   - Comprehensive tests for the sector functionality
   - Validates address formatting, parsing, and search operations

### Modified Files

1. **`lib/screens/shipment_input_screen.dart`**
   - Updated to use the new `LocationSelectorWidget`
   - Enhanced segment data structure to store city and sector information
   - Improved address handling in submission logic

## Usage Examples

### Creating a Shipment with Sectors

1. **Select Shipment Scope**: Choose "India Metros"
2. **Origin Selection**: 
   - Select "Delhi" as the city
   - Choose "Noida" as the sector (optional)
3. **Destination Selection**:
   - Select "Mumbai" as the city  
   - Choose "Andheri" as the sector (optional)
4. **Result**: Shipment created from "Noida, Delhi, India" to "Andheri, Mumbai, India"

### Address Formatting Examples

```dart
// With sector
IndianMetroSectors.getFormattedAddress('Delhi', 'Noida')
// Returns: "Noida, Delhi, India"

// Without sector  
IndianMetroSectors.getFormattedAddress('Mumbai', null)
// Returns: "Mumbai, India"
```

### Searching Sectors

```dart
// Search for sectors in Delhi containing "noi"
IndianMetroSectors.searchSectorsInCity('Delhi', 'noi')
// Returns: ['Noida']
```

## API Integration

The geocoding service automatically handles the enhanced address format:
- **Input**: "Noida, Delhi, India"
- **Geocoding**: Uses Google Geocoding API with the full address
- **Result**: More precise coordinates than city-level geocoding

## Benefits

1. **Improved Accuracy**: Sector-level addressing provides more precise pickup and delivery locations
2. **Better User Experience**: Familiar area names instead of just city names
3. **Enhanced Logistics**: Drivers and logistics partners can better understand delivery locations
4. **Scalable**: Easy to add new cities and sectors as the service expands

## Future Enhancements

1. **Pin Code Integration**: Link sectors with postal codes for additional validation
2. **Popular Landmarks**: Add well-known landmarks as reference points
3. **GPS Validation**: Cross-reference selected sectors with GPS coordinates
4. **Delivery Time Estimation**: Use sector-specific data for more accurate delivery estimates

## Testing

Run the sector functionality tests:

```bash
flutter test test/sector_functionality_test.dart
```

All tests validate:
- City and sector data retrieval
- Address formatting and parsing
- Search functionality
- Data integrity

This feature significantly enhances the user experience for logistics operations within Indian metropolitan areas while maintaining full backward compatibility with existing functionality.