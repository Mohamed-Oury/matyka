import 'package:flutter/material.dart';

/// Palette extraite directement du logo officiel MATYKA ÉPICES (Saveurs authentiques).
class AppTheme {
  static const Color matykaGold = Color(0xFF986821);
  static const Color chiliRed = Color(0xFFCC2510);
  static const Color paprika = Color(0xFFB92E0D);
  static const Color saffron = Color(0xFFEB8312);
  static const Color herbGreen = Color(0xFF707D35);
  static const Color validatedGreen = Color(0xFF566B24);
  static const Color parchment = Color(0xFFE7DFD4);
  static const Color cream = Color(0xFFF3ECE3);
  static const Color espresso = Color(0xFF481B06);

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: matykaGold,
      primary: matykaGold,
      secondary: chiliRed,
      tertiary: saffron,
      surface: cream,
      onSurface: espresso,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: cream,
      appBarTheme: const AppBarTheme(
        backgroundColor: parchment,
        foregroundColor: espresso,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: espresso,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: parchment,
        indicatorColor: matykaGold.withValues(alpha: 0.22),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? espresso : espresso.withValues(alpha: 0.72),
          );
        }),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0.6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: matykaGold.withValues(alpha: 0.22)),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: paprika,
        foregroundColor: Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: matykaGold.withValues(alpha: 0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: matykaGold.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: matykaGold, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: matykaGold,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
