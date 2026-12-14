import 'package:flutter/material.dart';

/// EnzyXNova palette — teal dominant, lavender secondary, pink accent,
/// yellow reserved for small highlights only.
class Palette {
  static const teal = Color(0xFF20B2AA);
  static const darkTeal = Color(0xFF147D78);
  static const babyPink = Color(0xFFF8C8DC);
  static const softPink = Color(0xFFFCE7F0);
  static const sunYellow = Color(0xFFFFD84D);
  static const lavender = Color(0xFFDCCCF6);
  static const softLavender = Color(0xFFF2ECFB);
  static const white = Color(0xFFFFFFFF);
  static const lightBg = Color(0xFFF8FAFA);
  static const darkText = Color(0xFF243333);
  static const mutedText = Color(0xFF6B8080);
  static const line = Color(0xFFE4EDED);

  static const success = Color(0xFF1FA97F);
  static const warn = Color(0xFFE0A227);
  static const danger = Color(0xFFE2685F);
}

class Insets {
  static const xs = 6.0;
  static const s = 12.0;
  static const m = 18.0;
  static const l = 26.0;
  static const xl = 38.0;
}

class Radii {
  static const card = BorderRadius.all(Radius.circular(22));
  static const chip = BorderRadius.all(Radius.circular(30));
  static const field = BorderRadius.all(Radius.circular(16));
  static const sheet = BorderRadius.vertical(top: Radius.circular(30));
}

/// One soft shadow recipe used across the app.
const kSoftShadow = [
  BoxShadow(color: Color(0x14147D78), blurRadius: 24, offset: Offset(0, 10)),
];

ThemeData buildEnzyTheme() {
  final base = ThemeData.light(useMaterial3: true);
  final text = base.textTheme.apply(
    bodyColor: Palette.darkText,
    displayColor: Palette.darkText,
  );

  return base.copyWith(
    scaffoldBackgroundColor: Palette.lightBg,
    colorScheme: const ColorScheme.light(
      primary: Palette.teal,
      onPrimary: Colors.white,
      secondary: Palette.lavender,
      onSecondary: Palette.darkText,
      tertiary: Palette.babyPink,
      surface: Palette.white,
      onSurface: Palette.darkText,
      error: Palette.danger,
    ),
    textTheme: text.copyWith(
      displaySmall: text.displaySmall?.copyWith(
        fontSize: 34, height: 1.12, fontWeight: FontWeight.w700, letterSpacing: -0.8),
      headlineSmall: text.headlineSmall?.copyWith(
        fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.4),
      titleMedium: text.titleMedium?.copyWith(
        fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: -0.2),
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 14.5, height: 1.5),
      bodySmall: text.bodySmall?.copyWith(
        fontSize: 12.8, height: 1.45, color: Palette.mutedText),
      labelLarge: text.labelLarge?.copyWith(fontSize: 14.5, fontWeight: FontWeight.w700),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Palette.lightBg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      iconTheme: IconThemeData(color: Palette.darkText),
      titleTextStyle: TextStyle(
        color: Palette.darkText, fontSize: 18,
        fontWeight: FontWeight.w700, letterSpacing: -0.3),
    ),
    dividerTheme: const DividerThemeData(color: Palette.line, thickness: 1, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Palette.teal,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        shape: const RoundedRectangleBorder(borderRadius: Radii.field),
        textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Palette.darkTeal,
        minimumSize: const Size.fromHeight(54),
        side: const BorderSide(color: Palette.teal, width: 1.4),
        shape: const RoundedRectangleBorder(borderRadius: Radii.field),
        textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: Palette.darkTeal),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Palette.white,
      hintStyle: TextStyle(color: Palette.mutedText, fontSize: 14),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: Radii.field, borderSide: BorderSide(color: Palette.line)),
      enabledBorder: OutlineInputBorder(
        borderRadius: Radii.field, borderSide: BorderSide(color: Palette.line)),
      focusedBorder: OutlineInputBorder(
        borderRadius: Radii.field, borderSide: BorderSide(color: Palette.teal, width: 1.6)),
      errorBorder: OutlineInputBorder(
        borderRadius: Radii.field, borderSide: BorderSide(color: Palette.danger, width: 1.4)),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: Radii.field, borderSide: BorderSide(color: Palette.danger, width: 1.6)),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: Palette.softLavender,
      side: BorderSide.none,
      labelStyle: const TextStyle(
        color: Palette.darkText, fontSize: 12.5, fontWeight: FontWeight.w600),
      shape: const RoundedRectangleBorder(borderRadius: Radii.chip),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Palette.darkText,
      contentTextStyle: TextStyle(color: Colors.white, fontSize: 14),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
