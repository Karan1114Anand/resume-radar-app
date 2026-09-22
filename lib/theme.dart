import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Vintage-paper office palette, ported 1:1 from the web app's
/// `tailwind.config.ts` so both clients read as the same product.
class AppColors {
  static const cream = Color(0xFFF5EEDB); // copy paper
  static const parchment = Color(0xFFEFE3C6); // aged memo
  static const manila = Color(0xFFE6D4A8); // folder
  static const ink = Color(0xFF2B2622); // typewriter black-brown
  static const faded = Color(0xFF6B6152); // faded typewriter ink
  static const corp = Color(0xFF123F63); // corporate blue
  static const corpLight = Color(0xFF3E6E96);
  static const stamp = Color(0xFF9E2B1E); // red rubber stamp
  static const highlight = Color(0xFFF0CE3E); // highlighter yellow
  static const sage = Color(0xFF6E8253); // "approved" green
  static const cork = Color(0xFFC8A06A);
}

class AppTheme {
  static TextStyle typewriter({double? fontSize, FontWeight? fontWeight, Color? color, double? letterSpacing}) =>
      GoogleFonts.specialElite(fontSize: fontSize, fontWeight: fontWeight, color: color, letterSpacing: letterSpacing);

  static TextStyle serif({double? fontSize, FontWeight? fontWeight, Color? color, double? height}) =>
      GoogleFonts.bitter(fontSize: fontSize, fontWeight: fontWeight, color: color, height: height);

  static ThemeData build() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.corp, brightness: Brightness.light).copyWith(
        primary: AppColors.corp,
        secondary: AppColors.stamp,
        surface: AppColors.cream,
      ),
      scaffoldBackgroundColor: AppColors.cream,
    );

    return base.copyWith(
      textTheme: GoogleFonts.bitterTextTheme(base.textTheme).apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.corp,
        foregroundColor: AppColors.cream,
        centerTitle: false,
        titleTextStyle: typewriter(fontSize: 18, color: AppColors.cream, letterSpacing: 0.5),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cream,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: BorderSide(color: AppColors.ink.withValues(alpha: 0.35)),
        ),
        margin: EdgeInsets.zero,
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.parchment,
        side: BorderSide(color: AppColors.ink.withValues(alpha: 0.3)),
        labelStyle: typewriter(fontSize: 11, color: AppColors.ink),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.corp,
          foregroundColor: AppColors.cream,
          textStyle: typewriter(fontSize: 13, letterSpacing: 0.8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          side: BorderSide(color: AppColors.ink.withValues(alpha: 0.5)),
          textStyle: typewriter(fontSize: 13, letterSpacing: 0.8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.corp,
          textStyle: typewriter(fontSize: 12, letterSpacing: 0.6),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cream,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: BorderSide(color: AppColors.ink.withValues(alpha: 0.4)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: BorderSide(color: AppColors.ink.withValues(alpha: 0.4)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: const BorderSide(color: AppColors.corp, width: 1.5),
        ),
        labelStyle: typewriter(fontSize: 11, color: AppColors.faded),
        hintStyle: serif(fontSize: 13, color: AppColors.faded),
      ),
      dividerColor: AppColors.ink.withValues(alpha: 0.15),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.corp,
        selectedItemColor: AppColors.highlight,
        unselectedItemColor: AppColors.cream.withValues(alpha: 0.65),
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}
