import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// KarsaBahan Design System — Clean Light Theme (SaaS-style, Slate palette)
class AppTheme {
  AppTheme._();

  // Color tokens — Light palette
  static const Color surface = Color(0xFFF8FAFC);         // Slate 50
  static const Color surfaceCard = Color(0xFFFFFFFF);     // White cards
  static const Color surfaceElevated = Color(0xFFF1F5F9); // Slate 100 — inputs
  static const Color accent = Color(0xFF2563EB);          // Blue 600
  static const Color accentGreen = Color(0xFF16A34A);     // Green 600
  static const Color accentRed = Color(0xFFDC2626);       // Red 600
  static const Color accentOrange = Color(0xFFD97706);    // Amber 600
  static const Color textPrimary = Color(0xFF0F172A);     // Slate 900
  static const Color textMuted = Color(0xFF64748B);       // Slate 500
  static const Color border = Color(0xFFE2E8F0);          // Slate 200

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: surface,
      colorScheme: const ColorScheme.light(
        primary: accent,
        secondary: accentGreen,
        surface: surfaceCard,
        error: accentRed,
        onPrimary: Colors.white,
        onSurface: textPrimary,
      ),
      textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme).apply(
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceCard,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceElevated,
        hintStyle: GoogleFonts.inter(color: textMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: accent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: accentRed),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accent,
          side: const BorderSide(color: accent),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      dividerColor: border,
      dividerTheme: const DividerThemeData(color: border, space: 1),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: textPrimary,
        contentTextStyle: GoogleFonts.inter(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static Color domainColor(String domain) {
    switch (domain) {
      case 'Elektronika': return accent;
      case 'Mekanik': return accentOrange;
      case 'Kimia': return accentGreen;
      default: return textMuted;
    }
  }

  static IconData domainIcon(String domain) {
    switch (domain) {
      case 'Elektronika': return Icons.memory_rounded;
      case 'Mekanik': return Icons.settings_rounded;
      case 'Kimia': return Icons.science_rounded;
      default: return Icons.category_rounded;
    }
  }
}
