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
import 'package:logistics_supply_app/screens/analytics_dashboard_screen.dart';
import 'package:logistics_supply_app/screens/live_tracking_screen.dart';

import 'package:logistics_supply_app/models/shipment.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:logistics_supply_app/services/theme_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    // Load environment variables
    await dotenv.load(fileName: ".env");
    print('Environment variables loaded successfully');
  } catch (e) {
    print('Error loading .env file: $e');
  }
  
  try {
    // Initialize Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('Firebase initialized successfully');
  } catch (e) {
    print('Error initializing Firebase: $e');
  }
  
  debugPaintSizeEnabled = false;
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Logistics Supply App',
            theme: themeProvider.lightTheme,
            darkTheme: themeProvider.darkTheme,
            themeMode: themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            home: StreamBuilder<User?>(
              stream: FirebaseAuth.instance.authStateChanges(),
              builder: (context, snapshot) {
                // Handle connection states
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                
                // Handle errors
                if (snapshot.hasError) {
                  return Scaffold(
                    body: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error, color: Colors.red, size: 48),
                          const SizedBox(height: 16),
                          const Text(
                            'Error loading app',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Please check your internet connection and try again.',
                            style: TextStyle(color: Colors.grey[600]),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              // Try to reload the app
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(builder: (context) => const MyApp()),
                              );
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                
                // Show appropriate screen based on authentication state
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
              '/my_shipments_active': (context) => const PastShipmentScreen(statusFilter: 'booked'),
              '/analytics': (context) => const AnalyticsDashboardScreen(),
              '/live_tracking': (context) => const LiveTrackingScreen(),
              '/dedicated_tracking': (context) => const LiveTrackingScreen(), // Placeholder, will be updated when needed

            },
          );
        },
      ),
    );
  }
}