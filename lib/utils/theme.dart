import 'package:flutter/material.dart';

// ============================================================
// App theme — SOFT CYBER (eye-friendly)
// Lighter colors, subtle glow, no harsh neon
// ============================================================

class AppTheme {
  // Core colors — softer cyber palette (easy on eyes)
  static const Color primary = Color(0xFF4DD0E1);       // soft cyan (not harsh neon)
  static const Color primaryDark = Color(0xFF26A69A);    // teal
  static const Color secondary = Color(0xFF66BB6A);      // soft green
  static const Color accent = Color(0xFF9575CD);         // soft purple
  static const Color background = Color(0xFF0A0F1C);     // dark navy (lighter than pure black)
  static const Color surface = Color(0xFF111726);        // card background
  static const Color surfaceLight = Color(0xFF1C2640);   // lighter card
  static const Color textPrimary = Color(0xFFECEFF4);    // off-white (not pure white)
  static const Color textSecondary = Color(0xFF7A9CC6);  // lighter blue-gray (readable)
  static const Color success = Color(0xFF66BB6A);
  static const Color warning = Color(0xFFFFB74D);
  static const Color error = Color(0xFFEF5350);
  static const Color gold = Color(0xFFFFD54F);

  // Subtle glow (reduced from previous intense neon)
  static List<BoxShadow> neonGlow(Color color, {double intensity = 0.15}) {
    return [
      BoxShadow(
        color: color.withOpacity(intensity),
        blurRadius: 8,
        spreadRadius: 0,
        offset: const Offset(0, 2),
      ),
    ];
  }

  // Gradients — softer
  static LinearGradient get primaryGradient => const LinearGradient(
    colors: [Color(0xFF4DD0E1), Color(0xFF26A69A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient get bgGradient => const LinearGradient(
    colors: [Color(0xFF0A0F1C), Color(0xFF0D1320), Color(0xFF0A0F1C)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static LinearGradient get cardGradient => LinearGradient(
    colors: [
      const Color(0xFF111726).withOpacity(0.95),
      const Color(0xFF1C2640).withOpacity(0.75),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: secondary,
        surface: surface,
        onPrimary: Colors.black,
        onSurface: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: primary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: primary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
      cardTheme: CardTheme(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: primary.withOpacity(0.08), width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.black,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: primary.withOpacity(0.3), width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary.withOpacity(0.15), width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary.withOpacity(0.15), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle: const TextStyle(color: textSecondary),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }
}
