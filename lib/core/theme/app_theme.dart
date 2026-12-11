import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// TrekGuard AI Design System — Material 3
/// High-contrast outdoor UI, Dark Mode first
class AppTheme {
  AppTheme._();

  // ─── Color Palette ────────────────────────────────────────────────
  static const Color _primaryGreen = Color(0xFF2ECC71);
  static const Color _primaryDark = Color(0xFF27AE60);
  static const Color _accentOrange = Color(0xFFF39C12);
  static const Color _dangerRed = Color(0xFFE74C3C);
  static const Color _warningYellow = Color(0xFFF1C40F);
  static const Color _safeBlue = Color(0xFF3498DB);

  static const Color _darkSurface = Color(0xFF181E2C);
  static const Color _darkCard = Color(0xFF20283A);
  static const Color _darkBackground = Color(0xFF0F1320);
  static const Color _darkBorder = Color(0xFF313B52);
  static const Color _darkTextPrimary = Color(0xFFF4F7FA);
  static const Color _darkTextSecondary = Color(0xFFB0BAC9);

  static const Color _lightSurface = Color(0xFFF8FFFE);
  static const Color _lightCard = Color(0xFFFFFFFF);
  static const Color _lightBackground = Color(0xFFF0F7F4);

  // ─── Semantic Colors (exported for use in widgets) ────────────────
  static const Color dangerColor = _dangerRed;
  static const Color warningColor = _warningYellow;
  static const Color safeColor = _primaryGreen;
  static const Color infoColor = _safeBlue;
  static const Color accentColor = _accentOrange;
  static const Color textSecondary = _darkTextSecondary;

  // ─── Typography ───────────────────────────────────────────────────
  static TextTheme _buildTextTheme(Color textColor) {
    return GoogleFonts.outfitTextTheme(
      TextTheme(
        displayLarge: TextStyle(
          fontSize: 57, fontWeight: FontWeight.w700, color: textColor,
          letterSpacing: -0.25,
        ),
        displayMedium: TextStyle(
          fontSize: 45, fontWeight: FontWeight.w600, color: textColor,
        ),
        headlineLarge: TextStyle(
          fontSize: 32, fontWeight: FontWeight.w700, color: textColor,
        ),
        headlineMedium: TextStyle(
          fontSize: 28, fontWeight: FontWeight.w600, color: textColor,
        ),
        headlineSmall: TextStyle(
          fontSize: 24, fontWeight: FontWeight.w600, color: textColor,
        ),
        titleLarge: TextStyle(
          fontSize: 22, fontWeight: FontWeight.w600, color: textColor,
        ),
        titleMedium: TextStyle(
          fontSize: 16, fontWeight: FontWeight.w500, color: textColor,
          letterSpacing: 0.15,
        ),
        titleSmall: TextStyle(
          fontSize: 14, fontWeight: FontWeight.w500, color: textColor,
          letterSpacing: 0.1,
        ),
        bodyLarge: TextStyle(fontSize: 16, color: textColor),
        bodyMedium: TextStyle(fontSize: 14, color: textColor),
        bodySmall: TextStyle(fontSize: 12, color: textColor),
        labelLarge: TextStyle(
          fontSize: 14, fontWeight: FontWeight.w600, color: textColor,
          letterSpacing: 0.1,
        ),
      ),
    );
  }

  // ─── Dark Theme (Primary — outdoor use) ───────────────────────────
  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.dark(
      primary: _primaryGreen,
      onPrimary: Colors.black,
      primaryContainer: _primaryDark,
      onPrimaryContainer: Colors.white,
      secondary: _accentOrange,
      onSecondary: Colors.black,
      error: _dangerRed,
      onError: Colors.white,
      surface: _darkSurface,
      onSurface: _darkTextPrimary,
      onSurfaceVariant: _darkTextSecondary,
      surfaceContainerHighest: _darkCard,
      outline: _darkBorder,
      shadow: Colors.black.withAlpha(120),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _darkBackground,
      textTheme: _buildTextTheme(_darkTextPrimary),
      iconTheme: const IconThemeData(color: _darkTextPrimary),
      cardTheme: CardTheme(
        color: _darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _darkBorder, width: 1),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: _darkBackground,
        foregroundColor: _darkTextPrimary,
        iconTheme: const IconThemeData(color: _darkTextPrimary),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.outfit(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: _darkTextPrimary,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: _darkSurface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: _primaryGreen.withAlpha(45),
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: _primaryGreen, size: 24);
          }
          return const IconThemeData(color: _darkTextSecondary, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return GoogleFonts.outfit(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _primaryGreen,
            );
          }
          return GoogleFonts.outfit(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: _darkTextSecondary,
          );
        }),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: _darkCard,
        selectedItemColor: _primaryGreen,
        unselectedItemColor: _darkTextSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      dialogTheme: DialogTheme(
        backgroundColor: _darkCard,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.outfit(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: _darkTextPrimary,
        ),
        contentTextStyle: GoogleFonts.outfit(
          fontSize: 14,
          color: _darkTextSecondary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: _darkBorder),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: _darkCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF283248),
        contentTextStyle: GoogleFonts.outfit(
          color: _darkTextPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: _darkBorder),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryGreen,
          foregroundColor: Colors.black,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.outfit(
            fontSize: 15, fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _darkCard,
        hintStyle: const TextStyle(color: Color(0xFF8C99AE)),
        labelStyle: const TextStyle(color: _darkTextSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _primaryGreen, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16, vertical: 14,
        ),
      ),
      dividerColor: _darkBorder,
    );
  }

  // ─── Light Theme (Outdoor daytime) ────────────────────────────────
  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.light(
      primary: _primaryDark,
      onPrimary: Colors.white,
      primaryContainer: _primaryGreen.withAlpha(30),
      secondary: _accentOrange,
      error: _dangerRed,
      surface: _lightSurface,
      onSurface: const Color(0xFF1A2332),
      surfaceContainerHighest: _lightCard,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _lightBackground,
      textTheme: _buildTextTheme(const Color(0xFF1A2332)),
      cardTheme: CardTheme(
        color: _lightCard,
        elevation: 2,
        shadowColor: Colors.black.withAlpha(20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: _lightBackground,
        foregroundColor: const Color(0xFF1A2332),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.outfit(
          fontSize: 18, fontWeight: FontWeight.w600,
          color: const Color(0xFF1A2332),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryDark,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.outfit(
            fontSize: 15, fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
