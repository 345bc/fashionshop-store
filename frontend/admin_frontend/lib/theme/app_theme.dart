import 'package:flutter/material.dart';

import 'admin_font.dart';

class AppAnimations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 500);
  static const Duration toastDuration = Duration(seconds: 3);
}

class AppLayoutMetrics {
  static const double compactNavigation = 1000;
  static const double stackedHeader = 600;
  static const double actionGap = 12;
  static const double sectionGap = 16;
}

class AppTheme {
  static const AdminFont font = AdminFont.beVietnamPro;
  static const AdminFont headingFont = AdminFont.sourceSerif4;

  static const Color primary = Color(0xFF171717);
  static const Color secondary = Color(0xFF525252);
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFF6F6F6);
  static const Color border = Color(0xFFE1E1E1);
  static const Color borderLight = Color(0xFFEEEEEE);
  static const Color text = Color(0xFF171717);
  static const Color textSecondary = Color(0xFF606060);
  static const Color textMuted = Color(0xFF6B6B6B);

  static const Color accent = Color(0xFF262626);
  static const Color selection = Color(0xFFE8E8E8);

  // Status colors
  static const Color success = Color(0xFF187044);
  static const Color warning = Color(0xFF93600B);
  static const Color danger = Color(0xFFAD302B);
  static const Color error = danger;
  static const Color info = Color(0xFF245995);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: font.style().fontFamily,
      brightness: Brightness.light,
      primaryColor: primary,
      scaffoldBackgroundColor: surface,
      colorScheme: const ColorScheme.light(
        primary: accent,
        onPrimary: Colors.white,
        primaryContainer: selection,
        onPrimaryContainer: text,
        onSurface: text,
        onSurfaceVariant: textSecondary,
        outline: textMuted,
        outlineVariant: border,
        secondary: secondary,
        surface: background,
        error: danger,
      ),
      textTheme: font.textTheme().copyWith(
        displayLarge: headingFont.style(
          color: text,
          fontWeight: FontWeight.w600,
          fontSize: 48,
        ),
        displayMedium: headingFont.style(
          color: text,
          fontWeight: FontWeight.w600,
          fontSize: 40,
        ),
        displaySmall: headingFont.style(
          color: text,
          fontWeight: FontWeight.w600,
          fontSize: 34,
        ),
        headlineMedium: headingFont.style(
          color: text,
          fontWeight: FontWeight.w600,
          fontSize: 28,
        ),
        headlineLarge: headingFont.style(
          color: text,
          fontWeight: FontWeight.w600,
          fontSize: 32,
        ),
        headlineSmall: headingFont.style(
          color: text,
          fontWeight: FontWeight.w600,
          fontSize: 24,
        ),
        titleLarge: headingFont.style(
          color: text,
          fontWeight: FontWeight.w600,
          fontSize: 21,
        ),
        titleMedium: font.style(
          color: text,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        titleSmall: font.style(
          color: text,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        bodyLarge: font.style(
          color: text,
          fontWeight: FontWeight.w400,
          fontSize: 14,
        ),
        bodyMedium: font.style(
          color: text,
          fontWeight: FontWeight.w400,
          fontSize: 13,
        ),
        bodySmall: font.style(
          color: textSecondary,
          fontWeight: FontWeight.w400,
          fontSize: 13,
        ),
        labelLarge: font.style(
          color: text,
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
        labelMedium: font.style(
          color: text,
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
        labelSmall: font.style(
          color: textSecondary,
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        elevation: 0,
        iconTheme: const IconThemeData(color: text),
        titleTextStyle: headingFont.style(
          color: text,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      focusColor: accent.withValues(alpha: 0.16),
      inputDecorationTheme: InputDecorationTheme(
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: accent, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: danger, width: 2),
        ),
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1),
      cardTheme: CardThemeData(
        color: background,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: border, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: font.style(fontWeight: FontWeight.w500, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          side: const BorderSide(color: border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: font.style(fontWeight: FontWeight.w500, fontSize: 14),
        ),
      ),
    );
  }
}
