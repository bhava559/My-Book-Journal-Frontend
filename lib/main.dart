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
      primaryColor: const Color(0xFF374151),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF374151),
        primary: const Color(0xFF374151),
        secondary: const Color(0xFF374151),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF374151),
        foregroundColor: Colors.white,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Color(0xFF374151),
        foregroundColor: Colors.white,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF374151),
          foregroundColor: Colors.white,
        ),
      ),
      iconTheme: const IconThemeData(color: Color(0xFF374151)),
    );
  }
}
