// lib/services/theme_provider.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  bool _isDarkMode = false;
  static const String _themeKey = 'isDarkMode';

  bool get isDarkMode => _isDarkMode;

  ThemeProvider() {
    _loadThemePreference();
  }

  Future<void> _loadThemePreference() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool(_themeKey) ?? false;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeKey, _isDarkMode);
    notifyListeners();
  }

  ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: Color(0xFF37474F),
        onPrimary: Color(0xFFFFFFFF),
        secondary: Color(0xFF546E7A),
        onSecondary: Color(0xFFFFFFFF),
        surface: Color(0xFFF8F9FA),
        onSurface: Color(0xFF263238),
        onSurfaceVariant: Color(0xFFFFFFFF),
        surfaceContainerHighest: Color(0xFF37474F),
        error: Color(0xFF78909C),
        onError: Color(0xFFFFFFFF),
        outline: Color(0xFFB0BEC5),
        shadow: Color(0xFF90A4AE),
        // Input field colors
        surfaceContainer: Color(0xFFECEFF1),
      ),
      scaffoldBackgroundColor: const Color(0xFFF8F9FA),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Color(0xFFCFD8DC), // Darker light grey for better contrast
        hintStyle: TextStyle(color: Color(0xFF546E7A)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: Color(0xFF90A4AE)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: Color(0xFF90A4AE)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: Color(0xFF37474F), width: 2),
        ),
      ),
    );
  }

  ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: Color(0xFF607D8B),
        onPrimary: Color(0xFF000000),
        secondary: Color(0xFF78909C),
        onSecondary: Color(0xFF000000),
        surface: Color(0xFF1E1E1E),
        onSurface: Color(0xFFE0E0E0),
        onSurfaceVariant: Color(0xFF2C2C2C),
        surfaceContainerHighest: Color(0xFF607D8B),
        error: Color(0xFFB0BEC5),
        onError: Color(0xFF000000),
        outline: Color(0xFF546E7A),
        shadow: Color(0xFF37474F),
        // Input field colors
        surfaceContainer: Color(0xFF37474F),
      ),
      scaffoldBackgroundColor: const Color(0xFF121212),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Color(0xFF263238), // Even darker grey for better contrast in dark mode
        hintStyle: TextStyle(color: Color(0xFF90A4AE)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: Color(0xFF546E7A)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: Color(0xFF546E7A)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: Color(0xFF607D8B), width: 2),
        ),
      ),
    );
  }
}
