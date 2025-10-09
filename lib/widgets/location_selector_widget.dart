// lib/widgets/location_selector_widget.dart
import 'package:flutter/material.dart';
import '../utils/indian_metro_sectors.dart';

class LocationSelectorWidget extends StatefulWidget {
  final String? initialCity;
  final String? initialSector;
  final String? initialLandmark;
  final bool isIndiaMetros;
  final Function(String city, String? sector, String? landmark) onLocationSelected;
  final String label;
  final bool enabled;

  const LocationSelectorWidget({
    super.key,
    this.initialCity,
    this.initialSector,
    this.initialLandmark,
    required this.isIndiaMetros,
    required this.onLocationSelected,
    required this.label,
    this.enabled = true,
  });

  @override
  State<LocationSelectorWidget> createState() => _LocationSelectorWidgetState();
}

class _LocationSelectorWidgetState extends State<LocationSelectorWidget> {
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _sectorController = TextEditingController();
  final TextEditingController _landmarkController = TextEditingController();
  String? _selectedCity;
  String? _selectedSector;
  String? _selectedLandmark;
  bool _showSectorField = false;
  bool _showLandmarkField = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialCity != null) {
      _selectedCity = widget.initialCity;
      _cityController.text = widget.initialCity!;
      
      if (widget.isIndiaMetros && IndianMetroSectors.hasSectors(widget.initialCity!)) {
        _showSectorField = true;
        if (widget.initialSector != null) {
          _selectedSector = widget.initialSector;
          _sectorController.text = widget.initialSector!;
          
          // Check if landmarks are available for this sector
          final landmarks = IndianMetroSectors.getLandmarksForSector(widget.initialCity!, widget.initialSector!);
          if (landmarks.isNotEmpty) {
            _showLandmarkField = true;
            if (widget.initialLandmark != null) {
              _selectedLandmark = widget.initialLandmark;
              _landmarkController.text = widget.initialLandmark!;
            }
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _cityController.dispose();
    _sectorController.dispose();
    _landmarkController.dispose();
    super.dispose();
  }

  void _onCitySelected(String city) {
    setState(() {
      _selectedCity = city;
      _cityController.text = city;
      _selectedSector = null;
      _selectedLandmark = null;
      _sectorController.clear();
      _landmarkController.clear();
      
      // Show sector field only for India metros with defined sectors
      _showSectorField = widget.isIndiaMetros && IndianMetroSectors.hasSectors(city);
      _showLandmarkField = false;
    });

    // If no sectors available, call the callback immediately
    if (!_showSectorField) {
      widget.onLocationSelected(city, null, null);
    }
  }

  void _onSectorSelected(String sector) {
    setState(() {
      _selectedSector = sector;
      _sectorController.text = sector;
      _selectedLandmark = null;
      _landmarkController.clear();
      
      // Show landmark field if landmarks are available for this sector
      if (_selectedCity != null) {
        final landmarks = IndianMetroSectors.getLandmarksForSector(_selectedCity!, sector);
        _showLandmarkField = landmarks.isNotEmpty;
      }
    });
    
    // Call the callback with city and sector
    if (_selectedCity != null) {
      widget.onLocationSelected(_selectedCity!, sector, null);
    }
  }

  void _onLandmarkSelected(String landmark) {
    setState(() {
      _selectedLandmark = landmark;
      _landmarkController.text = landmark;
    });
    
    // Call the callback with city, sector, and landmark
    if (_selectedCity != null && _selectedSector != null) {
      widget.onLocationSelected(_selectedCity!, _selectedSector!, landmark);
    }
  }

  List<String> _getCitySuggestions(String query) {
    if (!widget.isIndiaMetros) {
      // For global mode, return original country suggestions
      return _getCountrySuggestions().where((c) => 
        c.toLowerCase().contains(query.toLowerCase())).toList();
    }
    
    // For India metros, return metro cities
    return IndianMetroSectors.getMetroCities().where((city) =>
      city.toLowerCase().contains(query.toLowerCase())).toList();
  }

  List<String> _getSectorSuggestions(String query) {
    if (_selectedCity == null) return [];
    return IndianMetroSectors.searchSectorsInCity(_selectedCity!, query);
  }

  List<String> _getLandmarkSuggestions(String query) {
    if (_selectedCity == null || _selectedSector == null) return [];
    return IndianMetroSectors.searchLandmarksInSector(_selectedCity!, _selectedSector!, query);
  }

  // Global countries list (same as original)
  List<String> _getCountrySuggestions() {
    return const [
      'United States', 'Canada', 'Mexico', 'Brazil', 'Argentina', 'United Kingdom',
      'France', 'Germany', 'Italy', 'Spain', 'Netherlands', 'Sweden', 'Norway',
      'China', 'India', 'Japan', 'Australia', 'New Zealand', 'South Africa',
      'Nigeria', 'Egypt', 'United Arab Emirates', 'Saudi Arabia', 'Singapore',
      'Malaysia', 'Indonesia', 'Thailand', 'Vietnam', 'Philippines', 'South Korea',
      'Russia', 'Turkey', 'Israel', 'Colombia', 'Peru', 'Chile', 'Pakistan',
      'Bangladesh', 'Iran', 'Ukraine', 'Poland', 'Belgium', 'Switzerland',
      'Austria', 'Portugal', 'Greece', 'Ireland', 'Denmark', 'Finland',
      'Czech Republic', 'Hungary', 'Romania', 'Croatia', 'Serbia', 'Bulgaria',
      'Kenya', 'Ghana', 'Algeria', 'Morocco', 'Tunisia', 'Ethiopia',
      'Democratic Republic of the Congo', 'Tanzania', 'Uganda', 'Angola',
      'Mozambique', 'Madagascar', 'Cameroon', 'Côte d\'Ivoire', 'Niger',
      'Burkina Faso', 'Mali', 'Senegal', 'Guinea', 'Rwanda', 'Somalia', 'Chad',
      'Zimbabwe', 'Zambia', 'Dominican Republic', 'Cuba', 'Haiti', 'Guatemala',
      'Honduras', 'El Salvador', 'Nicaragua', 'Costa Rica', 'Panama', 'Venezuela',
      'Ecuador', 'Bolivia', 'Paraguay', 'Uruguay', 'Kazakhstan', 'Uzbekistan',
      'Afghanistan', 'Syria', 'Iraq', 'Yemen', 'Oman', 'Qatar', 'Bahrain',
      'Kuwait', 'Lebanon', 'Jordan', 'Palestine', 'Sri Lanka', 'Nepal',
      'Myanmar', 'Cambodia', 'Laos', 'Mongolia', 'North Korea', 'Fiji',
      'Papua New Guinea', 'Solomon Islands', 'Vanuatu', 'New Caledonia',
      'French Polynesia',
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: ValueKey('location_selector_${widget.label}'),
      children: [
        // City/Country Selection
        Autocomplete<String>(
          key: const ValueKey('city_autocomplete'),
          optionsBuilder: (textEditingValue) => _getCitySuggestions(textEditingValue.text),
          onSelected: _onCitySelected,
          fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
            // Sync with our internal controller
            controller.text = _cityController.text;
            controller.selection = _cityController.selection;
            
            return TextFormField(
              controller: controller,
              focusNode: focusNode,
              enabled: widget.enabled,
              decoration: InputDecoration(
                labelText: widget.isIndiaMetros ? 
                  widget.label.replaceAll('Country', 'City') : 
                  widget.label,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.location_city),
                filled: true,
                fillColor: widget.enabled ? Colors.grey.shade50 : Colors.grey.shade300,
              ),
              validator: (value) => value == null || value.trim().isEmpty ? 'Required' : null,
              onChanged: (value) {
                _cityController.text = value;
                // Reset sector selection when city changes
                if (_selectedCity != value) {
                  setState(() {
                    _selectedCity = null;
                    _selectedSector = null;
                    _sectorController.clear();
                    _showSectorField = false;
                  });
                }
              },
            );
          },
        ),
        
        // Sector Selection (only shown for India metros with defined sectors)
        if (_showSectorField) ...[
          const SizedBox(height: 12),
          Autocomplete<String>(
            key: const ValueKey('sector_autocomplete'),
            optionsBuilder: (textEditingValue) => _getSectorSuggestions(textEditingValue.text),
            onSelected: _onSectorSelected,
            fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
              // Sync with our internal controller
              controller.text = _sectorController.text;
              controller.selection = _sectorController.selection;
              
              return TextFormField(
                controller: controller,
                focusNode: focusNode,
                enabled: widget.enabled,
                decoration: InputDecoration(
                  labelText: 'Sector/Area (Optional)',
                  hintText: 'Select a sector in $_selectedCity',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.location_on),
                  filled: true,
                  fillColor: widget.enabled ? Colors.grey.shade50 : Colors.grey.shade300,
                ),
                onChanged: (value) {
                  _sectorController.text = value;
                  // If user clears the sector, still call the callback with city only
                  if (value.isEmpty && _selectedCity != null) {
                    widget.onLocationSelected(_selectedCity!, null, null);
                  }
                },
              );
            },
          ),
        ],
        
        // Landmark Selection (only shown when sector is selected and has landmarks)
        if (_showLandmarkField) ...[
          const SizedBox(height: 12),
          Autocomplete<String>(
            key: const ValueKey('landmark_autocomplete'),
            optionsBuilder: (textEditingValue) => _getLandmarkSuggestions(textEditingValue.text),
            onSelected: _onLandmarkSelected,
            fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
              // Sync with our internal controller
              controller.text = _landmarkController.text;
              controller.selection = _landmarkController.selection;
              
              return TextFormField(
                controller: controller,
                focusNode: focusNode,
                enabled: widget.enabled,
                decoration: InputDecoration(
                  labelText: 'Landmark (Optional)',
                  hintText: _selectedSector != null ? 'Select a landmark in $_selectedSector' : 'Select landmark',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.place),
                  filled: true,
                  fillColor: widget.enabled ? Colors.grey.shade50 : Colors.grey.shade300,
                ),
                onChanged: (value) {
                  _landmarkController.text = value;
                  // If user clears the landmark, still call the callback with city and sector
                  if (value.isEmpty && _selectedCity != null && _selectedSector != null) {
                    widget.onLocationSelected(_selectedCity!, _selectedSector!, null);
                  }
                },
              );
            },
          ),
        ],
      ],
    );
  }
}