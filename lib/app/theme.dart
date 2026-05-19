import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Theme Color System
  static const Color darkBg = Color(0xFF070A13);
  static const Color darkCard = Color(0xFF0F1424);
  static const Color darkBorder = Color(0xFF1E2640);

  static const Color cyberTeal = Color(0xFF00F2FF);
  static const Color neonPurple = Color(0xFF8B5CF6);
  static const Color activeEmerald = Color(0xFF10B981);
  static const Color alertOrange = Color(0xFFF59E0B);
  static const Color errorRed = Color(0xFFEF4444);

  static ThemeData get themeData {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBg,
      primaryColor: cyberTeal,
      colorScheme: const ColorScheme.dark(
        primary: cyberTeal,
        secondary: neonPurple,
        surface: darkCard,
        background: darkBg,
        error: errorRed,
      ),
      textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme)
          .copyWith(
            titleLarge: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              fontSize: 24,
              color: Colors.white,
              letterSpacing: 0.5,
            ),
            titleMedium: GoogleFonts.outfit(
              fontWeight: FontWeight.w600,
              fontSize: 18,
              color: Colors.white,
              letterSpacing: 0.2,
            ),
            bodyLarge: GoogleFonts.outfit(
              fontWeight: FontWeight.normal,
              fontSize: 16,
              height: 1.6,
              color: Colors.white.withOpacity(0.9),
            ),
            bodyMedium: GoogleFonts.outfit(
              fontWeight: FontWeight.normal,
              fontSize: 14,
              height: 1.5,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: darkBorder, width: 1.2),
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: cyberTeal,
        selectionColor: Color(0x3300F2FF),
        selectionHandleColor: cyberTeal,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkBg.withOpacity(0.5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cyberTeal, width: 1.5),
        ),
      ),
    );
  }

  // Premium Custom Box Decoration (Glassmorphism effect)
  static BoxDecoration glassBox({
    Color color = darkCard,
    double opacity = 0.85,
    double borderRadius = 16,
    Color borderColor = darkBorder,
    double borderWidth = 1.2,
  }) {
    return BoxDecoration(
      color: color.withOpacity(opacity),
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: borderColor, width: borderWidth),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.3),
          blurRadius: 16,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }
}
