import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyWrapper());
}

class MyWrapper extends StatelessWidget {
  const MyWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return const MyApp();
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return getMaterialApp();
  }

  Widget getMaterialApp() {
    return MaterialApp(
      title: 'Book Journal',
      home: const LoginScreen(),
      theme: getThemeData(),
      debugShowCheckedModeBanner: false,
    );
  }

  ThemeData getThemeData() {
    return ThemeData(
      primaryColor: const Color(0xFF374151), // Dark blue-gray
      colorScheme: const ColorScheme(
        primary: Color(0xFF374151), // Primary color for key elements
        primaryContainer: Color(0xFF6B7280), // Lighter gray for primary variant
        secondary: Color(0xFF2DD4BF), // Complementary orange for accents
        secondaryContainer: Color(0xFF99F6E4), // Light gray for background
        surface: Colors.white, // White for cards and surfaces
        error: Color(0xFFB91C1C), // Red for errors
        onPrimary: Colors.white, // Text/icons on primary color
        onSecondary: Colors.white, // Text on background
        onSurface: Color(0xFF111827), // Text on surfaces
        onError: Colors.white, // Text on error
        brightness: Brightness.light, // Light theme
      ),
      scaffoldBackgroundColor: const Color(0xFFF9FAFB), // Match background
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF374151), // Primary color for AppBar
        foregroundColor: Colors.white, // Text/icons on AppBar
        elevation: 0, // Flat design
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Color(0xFF2DD4BF), // Secondary color for FAB
        foregroundColor: Colors.white, // Text/icons on FAB
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2DD4BF), // Secondary color for buttons
          foregroundColor: Colors.white, // Text/icons on buttons
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12), // Rounded buttons
          ),
        ),
      ),
      cardTheme: CardTheme(
        color: Colors.white, // Surface color for cards
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          color: Color(0xFF111827),
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
        bodyLarge: TextStyle(color: Color(0xFF111827)), // Main text
        bodyMedium: TextStyle(color: Color(0xFF6B7280)), // Secondary text
      ),
      iconTheme: const IconThemeData(color: Color(0xFF374151)), // Primary color for icons
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: Color(0xFF2DD4BF), // Secondary color for progress bars
        linearTrackColor: Color(0xFFE5E7EB), // Light gray track
      ),
    );
  }
}
