import 'package:flutter/material.dart';

class AppColorScheme {
  // Using MaterialColor shades instead of hex
  static const Color lightGreen = Colors.lightGreenAccent;
  static const Color white = Colors.white;
  // static const Color lightBackground = Colors.lightGreen.shade50;
  static const Color black = Colors.black;
  // static const Color deepGreen = Colors.lightGreen.shade900;
  static const Color red = Colors.red;

  // Light Color Scheme
  static final ColorScheme lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Colors.lightGreen.shade800,
    onPrimary: Colors.white,
    primaryContainer: Colors.lightGreen.shade50,
    onPrimaryContainer: Colors.lightGreen.shade900,
    secondary: Colors.lightGreen.shade900,
    onSecondary: Colors.white,
    secondaryContainer: Colors.lightGreen.shade100,
    onSecondaryContainer: Colors.lightGreen.shade900,
    surface: Colors.lightGreen.shade100, //Colors.white,
    onSurface: Colors.lightGreen.shade900,
    surfaceContainerHighest: Colors.grey.shade50,
    onSurfaceVariant: Colors.black,
    error: Colors.red.shade700,
    onError: Colors.white,
    errorContainer: Colors.red.shade50,
    onErrorContainer: Colors.red.shade900,
    outline: Colors.grey.shade400,
    outlineVariant: Colors.grey.shade300,
    shadow: Colors.lightGreen.shade900,
    scrim: Colors.black,
    inverseSurface: Colors.grey.shade800,
    onInverseSurface: Colors.grey.shade200,
    inversePrimary: Colors.lightGreen.shade200,
  );

  // Dark Color Scheme
  static final ColorScheme darkColorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Colors.lightGreen.shade300,
    onPrimary: Colors.black, // Colors.lightGreen.shade900,
    primaryContainer: Colors.lightGreen.shade100,
    onPrimaryContainer: Colors.lightGreen.shade50,
    secondary: Colors.lightGreen.shade200,
    onSecondary: Colors.lightGreen.shade900,
    secondaryContainer: Colors.lightGreen.shade800,
    onSecondaryContainer: Colors.lightGreen.shade200,
    surface: Colors.grey.shade900,
    onSurface: Colors.grey.shade200,
    surfaceContainerHighest: Colors.grey.shade800,
    onSurfaceVariant: Colors.grey.shade400,
    error: Colors.red.shade700,
    onError: Colors.white,
    errorContainer: Colors.red.shade900,
    onErrorContainer: Colors.red.shade200,
    outline: Colors.grey.shade600,
    outlineVariant: Colors.grey.shade700,
    shadow: Colors.black,
    scrim: Colors.white,
    inverseSurface: Colors.grey.shade200,
    onInverseSurface: Colors.grey.shade800,
    inversePrimary: Colors.lightGreen.shade800,
  );

  // Semantic
  static const Color success = Colors.lightGreen;
  static const Color warning = Colors.orange;
  static const Color info = Colors.blue;

  // Recording specific
  static const Color recordingActive = Colors.red;
  static const Color recordingInactive = Colors.grey;
  static const Color waveform = Colors.lightGreen;
}

class AppTheme {
  // Light Theme
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    colorScheme: AppColorScheme.lightColorScheme,

    // Scaffold background
    scaffoldBackgroundColor: Colors.white,

    // App Bar
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColorScheme.lightColorScheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 1,
    ),

    // Card theme
    cardTheme: CardTheme(
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),

    // Elevated button
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColorScheme.lightColorScheme.primary,
        foregroundColor: AppColorScheme.lightColorScheme.onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),

    // Floating Action Button
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColorScheme.lightColorScheme.primary,
      foregroundColor: AppColorScheme.lightColorScheme.onPrimary,
    ),
  );

  // Dark Theme
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    colorScheme: AppColorScheme.darkColorScheme,
    scaffoldBackgroundColor: AppColorScheme.darkColorScheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColorScheme.darkColorScheme.surface,
      foregroundColor: AppColorScheme.darkColorScheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 1,
    ),
    cardTheme: CardTheme(
      color: AppColorScheme.darkColorScheme.surfaceContainerHighest,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColorScheme.darkColorScheme.primary,
        foregroundColor: AppColorScheme.darkColorScheme.onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColorScheme.darkColorScheme.primary,
      foregroundColor: AppColorScheme.darkColorScheme.onPrimary,
    ),
  );
}

// import 'package:flutter/material.dart';
//
// class AppColorScheme {
//   // Base colors from your palette
//   static const Color lightGreen = Color(0xFFc4f3a4);
//   static const Color white = Color(0xFFFFFFFF);
//   static const Color lightBackground = Color(0xFFD3E0D3);
//   static const Color black = Color(0xFF000000);
//   static const Color deepGreen = Color(0xFF1C2521);
//   static const Color red = Color(0xFFFF0000);
//
//   // Light Color Scheme - Optimized for white scaffold
//   static const ColorScheme lightColorScheme = ColorScheme(
//     brightness: Brightness.light,
//
//     // Primary - Olive Green
//     primary: Color(0xFF4C7C54), // Your olive green
//     onPrimary: Color(0xFFFFFFFF), // White text on olive
//     primaryContainer: Color(0xFFf6fff6),
//     // primaryContainer: Color(0xFFD4E8D6), // Very light olive for containers
//     onPrimaryContainer: Color(0xFF1A3B1F), // Dark green for text on light containers
//
//     // Secondary - Warm Terra Cotta (complements olive)
//     secondary: Color(0xFF1A3B1F), //Color(0xFFB07C5C), // Warm terra cotta
//     onSecondary: Color(0xFFFFFFFF), // White text
//     // secondaryContainer: Color(0xFFf6fff6),
//     secondaryContainer: Color(0xFFD4E8D6), //Color(0xFFF2E8E3), // Very light terra cotta
//     onSecondaryContainer: Color(0xFF3D2B22), // Dark brown for text
//
//     // Surfaces - Clean whites and subtle grays
//     surface: Color(0xFFFFFFFF), // Pure white (scaffold background)
//     onSurface: Color(0xFF1C2521), // Deep green for main text
//     surfaceContainerHighest: Color(0xFFF8FAF8), // Subtle off-white for elevated surfaces
//     onSurfaceVariant: Color(0xFF5A5F5A), // Medium gray for secondary text
//
//     // Error - Refined red
//     error: Color(0xFFD32F2F), // Material red (less harsh than pure red)
//     onError: Color(0xFFFFFFFF),
//     errorContainer: Color(0xFFFFEBEE), // Very light pink
//     onErrorContainer: Color(0xFFB71C1C), // Dark red for text
//
//     // Outline and borders
//     outline: Color(0xFFBDBDBD), // Light gray borders
//     outlineVariant: Color(0xFFE0E0E0), // Even lighter for subtle borders
//
//     // System colors
//     shadow: Color(0xFF1A3B1F), //Color(0xFF000000),
//     scrim: Color(0xFF000000),
//     inverseSurface: Color(0xFF2F322F),
//     onInverseSurface: Color(0xFFF0F2F0),
//     inversePrimary: Color(0xFFB8CCB9),
//   );
//
//   // Dark Color Scheme
//   static const ColorScheme darkColorScheme = ColorScheme(
//     brightness: Brightness.dark,
//
//     // Primary - Lighter olive for dark mode
//     primary: Color(0xFF8EAD94), // Lighter olive for visibility
//     onPrimary: Color(0xFF1A3B1F), // Dark green text
//     primaryContainer: Color(0xFF2F5C3A), // Medium dark olive
//     onPrimaryContainer: Color(0xFFD4E8D6), // Light green for text
//
//     // Secondary - Lighter terra cotta
//     secondary: Color(0xFFD4E8D6), // Color(0xFFD4A484), // Lighter terra cotta
//     onSecondary: Color(0xFF1A3B1F), //Color(0xFF3D2B22), // Dark brown text
//     secondaryContainer: Color(0xFFf6fff6), //Color(0xFF5C4036), // Dark brown container
//     onSecondaryContainer: Color(0xFFD4E8D6), //Color(0xFFF2E8E3), // Light text
//
//     // Surfaces - Dark grays with green tint
//     surface: Color(0xFF121412), // Very dark green-tinted background
//     onSurface: Color(0xFFE6E8E6), // Light gray text
//     surfaceContainerHighest: Color(0xFF252825), // Elevated surface
//     onSurfaceVariant: Color(0xFFB0B4B0), // Medium light gray
//
//     // Error - Dark mode red
//     error: Color(0xFFEF5350),
//     onError: Color(0xFFFFFFFF),
//     errorContainer: Color(0xFF8B1538),
//     onErrorContainer: Color(0xFFFFBBBB),
//
//     // Outline and borders
//     outline: Color(0xFF5A5F5A),
//     outlineVariant: Color(0xFF404540),
//
//     // System colors
//     shadow: Color(0xFF000000),
//     scrim: Color(0xFF000000),
//     inverseSurface: Color(0xFFE6E8E6),
//     onInverseSurface: Color(0xFF2F322F),
//     inversePrimary: Color(0xFF4C7C54),
//   );
//
//   // Semantic colors for specific use cases
//   static const Color success = Color(0xFF4CAF50);
//   static const Color warning = Color(0xFFFF9800);
//   static const Color info = Color(0xFF2196F3);
//
//   // Recording specific colors
//   static const Color recordingActive = Color(0xFFE53935); // Red for recording
//   static const Color recordingInactive = Color(0xFF757575); // Gray when not recording
//   static const Color waveform = Color(0xFF4C7C54); // Olive green for waveforms
// }
//
// // Theme configuration
// class AppTheme {
//   static ThemeData lightTheme = ThemeData(
//     useMaterial3: true,
//     colorScheme: AppColorScheme.lightColorScheme,
//
//     // Scaffold background
//     scaffoldBackgroundColor: Colors.white,
//
//     // App Bar
//     appBarTheme: const AppBarTheme(
//       backgroundColor: Colors.white,
//       foregroundColor: Color(0xFF1C2521),
//       elevation: 0,
//       scrolledUnderElevation: 1,
//     ),
//
//     // Card theme
//     cardTheme: CardTheme(
//       color: Colors.white,
//       elevation: 2,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(12),
//       ),
//     ),
//
//     // Elevated button
//     elevatedButtonTheme: ElevatedButtonThemeData(
//       style: ElevatedButton.styleFrom(
//         backgroundColor: const Color(0xFF4C7C54),
//         foregroundColor: Colors.white,
//         shape: RoundedRectangleBorder(
//           borderRadius: BorderRadius.circular(12),
//         ),
//       ),
//     ),
//
//     // Floating Action Button
//     floatingActionButtonTheme: const FloatingActionButtonThemeData(
//       backgroundColor: Color(0xFF4C7C54),
//       foregroundColor: Colors.white,
//     ),
//   );
//
//   static ThemeData darkTheme = ThemeData(
//     useMaterial3: true,
//     colorScheme: AppColorScheme.darkColorScheme,
//     scaffoldBackgroundColor: const Color(0xFF121412),
//     appBarTheme: const AppBarTheme(
//       backgroundColor: Color(0xFF121412),
//       foregroundColor: Color(0xFFE6E8E6),
//       elevation: 0,
//       scrolledUnderElevation: 1,
//     ),
//     cardTheme: CardTheme(
//       color: const Color(0xFF252825),
//       elevation: 4,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(12),
//       ),
//     ),
//     elevatedButtonTheme: ElevatedButtonThemeData(
//       style: ElevatedButton.styleFrom(
//         backgroundColor: const Color(0xFF8EAD94),
//         foregroundColor: const Color(0xFF1A3B1F),
//         shape: RoundedRectangleBorder(
//           borderRadius: BorderRadius.circular(12),
//         ),
//       ),
//     ),
//     floatingActionButtonTheme: const FloatingActionButtonThemeData(
//       backgroundColor: Color(0xFF8EAD94),
//       foregroundColor: Color(0xFF1A3B1F),
//     ),
//   );
// }
//
// // Usage example:
// /*
// MaterialApp(
//   theme: AppTheme.lightTheme,
//   darkTheme: AppTheme.darkTheme,
//   home: MyApp(),
// )
// */
