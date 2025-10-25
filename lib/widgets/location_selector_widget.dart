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
  final String? hintText; // Added hintText parameter
  final bool enabled;

  const LocationSelectorWidget({
    super.key,
    this.initialCity,
    this.initialSector,
    this.initialLandmark,
    required this.isIndiaMetros,
    required this.onLocationSelected,
    required this.label,
    this.hintText, // Added hintText parameter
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

  // Country to flag emoji mapping for Global mode
  static const Map<String, String> _countryFlags = {
    'United States': '🇺🇸',
    'Canada': '🇨🇦',
    'Mexico': '🇲🇽',
    'Brazil': '🇧🇷',
    'Argentina': '🇦🇷',
    'United Kingdom': '🇬🇧',
    'France': '🇫🇷',
    'Germany': '🇩🇪',
    'Italy': '🇮🇹',
    'Spain': '🇪🇸',
    'Netherlands': '🇳🇱',
    'Sweden': '🇸🇪',
    'Norway': '🇳🇴',
    'China': '🇨🇳',
    'India': '🇮🇳',
    'Japan': '🇯🇵',
    'Australia': '🇦🇺',
    'New Zealand': '🇳🇿',
    'South Africa': '🇿🇦',
    'Nigeria': '🇳🇬',
    'Egypt': '🇪🇬',
    'United Arab Emirates': '🇦🇪',
    'Saudi Arabia': '🇸🇦',
    'Singapore': '🇸🇬',
    'Malaysia': '🇲🇾',
    'Indonesia': '🇮🇩',
    'Thailand': '🇹🇭',
    'Vietnam': '🇻🇳',
    'Philippines': '🇵🇭',
    'South Korea': '🇰🇷',
    'Russia': '🇷🇺',
    'Turkey': '🇹🇷',
    'Israel': '🇮🇱',
    'Colombia': '🇨🇴',
    'Peru': '🇵🇪',
    'Chile': '🇨🇱',
    'Pakistan': '🇵🇰',
    'Bangladesh': '🇧🇩',
    'Iran': '🇮🇷',
    'Ukraine': '🇺🇦',
    'Poland': '🇵🇱',
    'Belgium': '🇧🇪',
    'Switzerland': '🇨🇭',
    'Austria': '🇦🇹',
    'Portugal': '🇵🇹',
    'Greece': '🇬🇷',
    'Ireland': '🇮🇪',
    'Denmark': '🇩🇰',
    'Finland': '🇫🇮',
    'Czech Republic': '🇨🇿',
    'Hungary': '🇭🇺',
    'Romania': '🇷🇴',
    'Croatia': '🇭🇷',
    'Serbia': '🇷🇸',
    'Bulgaria': '🇧🇬',
    'Kenya': '🇰🇪',
    'Ghana': '🇬🇭',
    'Algeria': '🇩🇿',
    'Morocco': '🇲🇦',
    'Tunisia': '🇹🇳',
    'Ethiopia': '🇪🇹',
    'Democratic Republic of the Congo': '🇨🇩',
    'Tanzania': '🇹🇿',
    'Uganda': '🇺🇬',
    'Angola': '🇦🇴',
    'Mozambique': '🇲🇿',
    'Madagascar': '🇲🇬',
    'Cameroon': '🇨🇲',
    'Côte d\'Ivoire': '🇨🇮',
    'Niger': '🇳🇪',
    'Burkina Faso': '🇧🇫',
    'Mali': '🇲🇱',
    'Senegal': '🇸🇳',
    'Guinea': '🇬🇳',
    'Rwanda': '🇷🇼',
    'Somalia': '🇸🇴',
    'Chad': '🇹🇩',
    'Zimbabwe': '🇿🇼',
    'Zambia': '🇿🇲',
    'Dominican Republic': '🇩🇴',
    'Cuba': '🇨🇺',
    'Haiti': '🇭🇹',
    'Guatemala': '🇬🇹',
    'Honduras': '🇭🇳',
    'El Salvador': '🇸🇻',
    'Nicaragua': '🇳🇮',
    'Costa Rica': '🇨🇷',
    'Panama': '🇵🇦',
    'Venezuela': '🇻🇪',
    'Ecuador': '🇪🇨',
    'Bolivia': '🇧🇴',
    'Paraguay': '🇵🇾',
    'Uruguay': '🇺🇾',
    'Kazakhstan': '🇰🇿',
    'Uzbekistan': '🇺🇿',
    'Afghanistan': '🇦🇫',
    'Syria': '🇸🇾',
    'Iraq': '🇮🇶',
    'Yemen': '🇾🇪',
    'Oman': '🇴🇲',
    'Qatar': '🇶🇦',
    'Bahrain': '🇧🇭',
    'Kuwait': '🇰🇼',
    'Lebanon': '🇱🇧',
    'Jordan': '🇯🇴',
    'Palestine': '🇵🇸',
    'Sri Lanka': '🇱🇰',
    'Nepal': '🇳🇵',
    'Myanmar': '🇲🇲',
    'Cambodia': '🇰🇭',
    'Laos': '🇱🇦',
    'Mongolia': '🇲🇳',
    'North Korea': '🇰🇵',
    'Fiji': '🇫🇯',
    'Papua New Guinea': '🇵🇬',
    'Solomon Islands': '🇸🇧',
    'Vanuatu': '🇻🇺',
    'New Caledonia': '🇳🇨',
    'French Polynesia': '🇵🇫',
  };

  // Indian metro city to famous monument emoji mapping
  static const Map<String, String> _indianMetroMonuments = {
    'Mumbai': '🌉', // Gateway of India - iconic arch monument
    'Delhi': '🕌', // Red Fort - UNESCO World Heritage site
    'Bengaluru': '🏛️', // Vidhana Soudha - state legislature building
    'Kolkata': '🏛️', // Victoria Memorial - white marble monument
    'Chennai': '🕍', // Kapaleeshwarar Temple - ancient Dravidian architecture
    'Hyderabad': '🏰', // Charminar - 16th century mosque with four minarets
    'Pune': '🏰', // Shaniwar Wada - historic fortification
    'Ahmedabad': '🕌', // Sabarmati Ashram - Gandhi's residence
    'Jaipur': '🏰', // Hawa Mahal - Palace of Winds
    'Surat': '🏛️', // Historic Dutch cemetery and colonial architecture
  };

  // Monument descriptions for tooltips
  static const Map<String, String> _monumentDescriptions = {
    'Mumbai': 'Gateway of India',
    'Delhi': 'Red Fort', 
    'Bengaluru': 'Vidhana Soudha',
    'Kolkata': 'Victoria Memorial',
    'Chennai': 'Kapaleeshwarar Temple',
    'Hyderabad': 'Charminar',
    'Pune': 'Shaniwar Wada',
    'Ahmedabad': 'Sabarmati Ashram',
    'Jaipur': 'Hawa Mahal',
    'Surat': 'Historic Architecture',
  };

  // Get appropriate leading widget based on mode and selection
  Widget? _getLeadingWidget(String location) {
    if (widget.isIndiaMetros) {
      final icon = _indianMetroMonuments[location];
      if (icon != null) {
        return Tooltip(
          message: _monumentDescriptions[location] ?? location,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                icon,
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ),
        );
      }
      // Fallback for Indian metros without specific icons
      return Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Icon(
          Icons.location_city,
          color: Colors.orange,
          size: 18,
        ),
      );
    } else {
      final flag = _countryFlags[location];
      if (flag != null) {
        return Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Center(
            child: Text(
              flag,
              style: const TextStyle(fontSize: 20),
            ),
          ),
        );
      }
      // Fallback for countries without flags
      return Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.blue.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Icon(
          Icons.public,
          color: Colors.blue,
          size: 18,
        ),
      );
    }
  }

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
  void didUpdateWidget(LocationSelectorWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // Reset state when mode changes from Global to Indian Metros or vice versa
    if (oldWidget.isIndiaMetros != widget.isIndiaMetros) {
      setState(() {
        _selectedCity = null;
        _selectedSector = null;
        _selectedLandmark = null;
        _cityController.clear();
        _sectorController.clear();
        _landmarkController.clear();
        _showSectorField = false;
        _showLandmarkField = false;
      });
    }
    
    // Update initial values when they change (for segment chaining)
    if (oldWidget.initialCity != widget.initialCity || 
        oldWidget.initialSector != widget.initialSector ||
        oldWidget.initialLandmark != widget.initialLandmark) {
      setState(() {
        if (widget.initialCity != null) {
          _selectedCity = widget.initialCity;
          _cityController.text = widget.initialCity!;
          
          if (widget.isIndiaMetros && IndianMetroSectors.hasSectors(widget.initialCity!)) {
            _showSectorField = true;
            if (widget.initialSector != null) {
              _selectedSector = widget.initialSector;
              _sectorController.text = widget.initialSector!;
              
              // Check if landmarks are available and set them
              final landmarks = IndianMetroSectors.getLandmarksForSector(widget.initialCity!, widget.initialSector!);
              if (landmarks.isNotEmpty) {
                _showLandmarkField = true;
                if (widget.initialLandmark != null) {
                  _selectedLandmark = widget.initialLandmark;
                  _landmarkController.text = widget.initialLandmark!;
                } else {
                  _selectedLandmark = null;
                  _landmarkController.clear();
                }
              } else {
                _showLandmarkField = false;
                _selectedLandmark = null;
                _landmarkController.clear();
              }
            } else {
              _selectedSector = null;
              _sectorController.clear();
              _showLandmarkField = false;
              _selectedLandmark = null;
              _landmarkController.clear();
            }
          } else {
            _showSectorField = false;
            _selectedSector = null;
            _sectorController.clear();
            _showLandmarkField = false;
            _selectedLandmark = null;
            _landmarkController.clear();
          }
        } else {
          _selectedCity = null;
          _selectedSector = null;
          _selectedLandmark = null;
          _cityController.clear();
          _sectorController.clear();
          _landmarkController.clear();
          _showSectorField = false;
          _showLandmarkField = false;
        }
      });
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
          optionsViewBuilder: (context, onSelected, options) {
            return Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 4.0,
                borderRadius: BorderRadius.circular(8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 200, maxWidth: 350),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(8.0),
                    itemCount: options.length,
                    shrinkWrap: true,
                    itemBuilder: (BuildContext context, int index) {
                      final String option = options.elementAt(index);
                      return InkWell(
                        onTap: () => onSelected(option),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                          child: Row(
                            children: [
                              _getLeadingWidget(option) ?? const SizedBox(width: 32),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  option,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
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
                hintText: widget.hintText, // Added hintText
                hintStyle: TextStyle(
                  color: Theme.of(context).brightness == Brightness.light
                      ? Colors.grey.shade700 // Darker hint text for light theme
                      : Colors.grey.shade400, // Lighter hint text for dark theme
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: _selectedCity != null 
                    ? Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: _getLeadingWidget(_selectedCity!),
                      )
                    : Icon(
                        widget.isIndiaMetros ? Icons.location_city : Icons.public,
                        color: Theme.of(context).primaryColor,
                      ),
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
                  labelText: 'Sector/Area (Required)',
                  hintText: 'Select a sector in $_selectedCity',
                  hintStyle: TextStyle(
                    color: Theme.of(context).brightness == Brightness.light
                        ? Colors.grey.shade700 // Darker hint text for light theme
                        : Colors.grey.shade400, // Lighter hint text for dark theme
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: Icon(
                    Icons.location_on,
                    color: Theme.of(context).colorScheme.primary,
                    shadows: const [
                      Shadow(
                        offset: Offset(1.0, 1.0),
                        blurRadius: 2.0,
                        color: Colors.black26,
                      ),
                    ],
                  ),
                  filled: true,
                  fillColor: widget.enabled ? Colors.grey.shade50 : Colors.grey.shade300,
                ),
                validator: widget.isIndiaMetros 
                    ? (value) => value == null || value.trim().isEmpty ? 'Sector is required for Indian Metro cities' : null
                    : null,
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
                  labelText: 'Landmark (Required)',
                  hintText: _selectedSector != null ? 'Select a landmark in $_selectedSector' : 'Select landmark',
                  hintStyle: TextStyle(
                    color: Theme.of(context).brightness == Brightness.light
                        ? Colors.grey.shade700 // Darker hint text for light theme
                        : Colors.grey.shade400, // Lighter hint text for dark theme
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: Icon(
                    Icons.place,
                    color: Theme.of(context).colorScheme.primary,
                    shadows: const [
                      Shadow(
                        offset: Offset(1.0, 1.0),
                        blurRadius: 2.0,
                        color: Colors.black26,
                      ),
                    ],
                  ),
                  filled: true,
                  fillColor: widget.enabled ? Colors.grey.shade50 : Colors.grey.shade300,
                ),
                validator: widget.isIndiaMetros && _showLandmarkField
                    ? (value) => value == null || value.trim().isEmpty ? 'Landmark is required' : null
                    : null,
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