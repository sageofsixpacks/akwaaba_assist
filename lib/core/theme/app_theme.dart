import 'package:flutter/material.dart';

/// Accessible Material 3 theme for Akwaaba Assist (`com.upsa.akwaaba_assist`).
///
/// Palette:
/// - Deep Teal Primary: `#0F5C5C`
/// - Warm Gold Accent: `#D49B27`
/// - Off-White / Cream Cards: `#FCFBF7` over `#F7F5EE` canvas
/// - High-Contrast Typography: `#101C1C` primary ink (`>= 12:1` contrast ratio)
class AppTheme {
  AppTheme._();

  static const Color deepTealPrimary = Color(0xFF0F5C5C);
  static const Color deepTealContainer = Color(0xFFD5ECEB);
  static const Color warmGoldAccent = Color(0xFFD49B27);
  static const Color warmGoldContainer = Color(0xFFFAF0D7);
  static const Color creamScaffoldBackground = Color(0xFFF7F5EE);
  static const Color creamCardSurface = Color(0xFFFCFBF7);
  static const Color highContrastInk = Color(0xFF101C1C);
  static const Color mutedInk = Color(0xFF3E4E4E);
  static const Color subtleBorder = Color(0xFFD8D4C8);

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: deepTealPrimary,
      primary: deepTealPrimary,
      onPrimary: Colors.white,
      primaryContainer: deepTealContainer,
      onPrimaryContainer: const Color(0xFF063333),
      secondary: warmGoldAccent,
      onSecondary: highContrastInk,
      secondaryContainer: warmGoldContainer,
      onSecondaryContainer: const Color(0xFF422E00),
      surface: creamCardSurface,
      onSurface: highContrastInk,
      onSurfaceVariant: mutedInk,
      outlineVariant: subtleBorder,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: creamScaffoldBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: creamScaffoldBackground,
        foregroundColor: highContrastInk,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      cardTheme: CardThemeData(
        color: creamCardSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: subtleBorder),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(
          color: highContrastInk,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
        titleMedium: TextStyle(
          color: highContrastInk,
          fontWeight: FontWeight.w800,
        ),
        bodyLarge: TextStyle(
          color: highContrastInk,
          height: 1.45,
        ),
        bodyMedium: TextStyle(
          color: highContrastInk,
          height: 1.45,
        ),
        bodySmall: TextStyle(
          color: mutedInk,
          height: 1.4,
        ),
        labelLarge: TextStyle(
          color: highContrastInk,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
