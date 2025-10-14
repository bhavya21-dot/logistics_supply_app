import 'package:flutter/material.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/rendering.dart';
import 'package:logistics_supply_app/firebase_options.dart';
import 'package:logistics_supply_app/screens/login_screen.dart';
import 'package:logistics_supply_app/screens/signup_screen.dart';
import 'package:logistics_supply_app/screens/modern_dashboard_screen.dart';
import 'package:logistics_supply_app/screens/past_shipment_screen.dart';
import 'package:logistics_supply_app/screens/shipment_input_screen.dart';
import 'package:logistics_supply_app/screens/alerts_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPaintSizeEnabled = false;
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Logistics Supply App',
      theme: ThemeData(
        useMaterial3: true,
        // Minimalistic cold color scheme for professional bulk ordering
        colorScheme: const ColorScheme(
          brightness: Brightness.light,
          primary: Color(0xFF37474F),      // Cool dark blue-grey
          onPrimary: Color(0xFFFFFFFF),    // White text on primary
          secondary: Color(0xFF546E7A),    // Muted blue-grey
          onSecondary: Color(0xFFFFFFFF),  // White text on secondary
          surface: Color(0xFFF8F9FA),      // Very light cool grey
          onSurface: Color(0xFF263238),    // Dark cool grey for text
          onSurfaceVariant: Color(0xFFFFFFFF),   // Pure white surface
          surfaceContainerHighest: Color(0xFF37474F), // Dark text on surface
          error: Color(0xFF78909C),        // Muted cool error color
          onError: Color(0xFFFFFFFF),      // White text on error
          outline: Color(0xFFB0BEC5),      // Light cool grey outline
          shadow: Color(0xFF90A4AE),       // Cool shadow
        ),
        // Minimalistic AppBar for professional look
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF37474F),
          foregroundColor: Color(0xFFFFFFFF),
          elevation: 0,
          titleTextStyle: TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 18,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.5,
          ),
        ),
        // Clean button styling for bulk operations
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF37474F),
            foregroundColor: const Color(0xFFFFFFFF),
            elevation: 1,
            shadowColor: const Color(0xFF90A4AE),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF8F9FA),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(
              color: Color(0xFFB0BEC5),
              width: 1,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(
              color: Color(0xFFB0BEC5),
              width: 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(
              color: Color(0xFF37474F),
              width: 2,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          labelStyle: const TextStyle(
            color: Color(0xFF546E7A),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        // Clean card design
        cardTheme: CardThemeData(
          elevation: 1,
          shadowColor: const Color(0xFF90A4AE).withOpacity(0.15),
          color: const Color(0xFFFFFFFF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(
              color: Color(0xFFECEFF1),
              width: 1,
            ),
          ),
        ),
        // Professional typography with enhanced readability
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            fontSize: 28.0, 
            fontWeight: FontWeight.w600, 
            color: Color(0xFF263238),
            letterSpacing: -0.5,
          ),
          headlineMedium: TextStyle(
            fontSize: 24.0, 
            fontWeight: FontWeight.w600, 
            color: Color(0xFF263238),
            letterSpacing: -0.25,
          ),
          headlineSmall: TextStyle(
            fontSize: 20.0, 
            fontWeight: FontWeight.w600, 
            color: Color(0xFF37474F),
          ),
          titleLarge: TextStyle(
            fontSize: 18.0, 
            fontWeight: FontWeight.w700, 
            color: Color(0xFF37474F),
            letterSpacing: 0.15,
          ),
          titleMedium: TextStyle(
            fontSize: 16.0, 
            fontWeight: FontWeight.w700, 
            color: Color(0xFF37474F),
            letterSpacing: 0.1,
          ),
          titleSmall: TextStyle(
            fontSize: 14.0, 
            fontWeight: FontWeight.w700, 
            color: Color(0xFF263238),
            letterSpacing: 0.1,
          ),
          bodyLarge: TextStyle(
            fontSize: 16.0, 
            fontWeight: FontWeight.w500, 
            color: Color(0xFF37474F),
            letterSpacing: 0.15,
          ),
          bodyMedium: TextStyle(
            fontSize: 14.0, 
            fontWeight: FontWeight.w600, 
            color: Color(0xFF37474F),
            letterSpacing: 0.1,
          ),
          bodySmall: TextStyle(
            fontSize: 12.0, 
            fontWeight: FontWeight.w600, 
            color: Color(0xFF546E7A),
            letterSpacing: 0.4,
          ),
          labelLarge: TextStyle(
            fontSize: 14.0, 
            fontWeight: FontWeight.w700, 
            color: Color(0xFF37474F),
            letterSpacing: 0.1,
          ),
        ),
        // Minimal divider styling
        dividerTheme: const DividerThemeData(
          color: Color(0xFFECEFF1),
          thickness: 1,
          space: 1,
        ),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasData) {
            return const ModernDashboardScreen();
          } else {
            return const LoginScreen();
          }
        },
      ),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),
        '/home': (context) => const ModernDashboardScreen(),
        '/new_shipment': (context) => const ShipmentInputScreen(),
        '/my_shipments': (context) => const PastShipmentScreen(),
        '/alerts': (context) => const AlertsScreen(),
      },
    );
  }
}