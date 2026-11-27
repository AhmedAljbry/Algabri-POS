import 'package:material_ui/material_ui.dart';

class AlgabriTheme {
  // Primary colors
  static const Color primaryBlue = Color(0xFF0F172A);
  static const Color accentGreen = Color(0xFF059669);

  // Status colors
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color errorRed = Color(0xFFDC2626);

  // Background and surface
  static const Color backgroundOffWhite = Color(0xFFF8FAFC);
  static const Color surfaceWhite = Color(0xFFFFFFFF);

  // Text colors
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF64748B);

  static ThemeData get darkTheme => ThemeData(
    useMaterial3: true,
    fontFamily: 'AlgabriSans',
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF020617),
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF10B981),
      brightness: Brightness.dark,
      surface: const Color(0xFF0F172A),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
  );

  static ThemeData get themeData {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'AlgabriSans',
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
      scaffoldBackgroundColor: backgroundOffWhite,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryBlue,
        primary: primaryBlue,
        secondary: accentGreen,
        error: errorRed,
        surface: surfaceWhite,
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: textPrimary),
        bodyMedium: TextStyle(color: textSecondary),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryBlue,
        foregroundColor: surfaceWhite,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: accentGreen,
        foregroundColor: surfaceWhite,
      ),
    );
  }
}
