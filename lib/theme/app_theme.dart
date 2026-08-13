import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static const String headingFont = 'DMSerifDisplay';
  static const String bodyFont = 'DMSans';

  static ThemeData light() => _build(
        brightness: Brightness.light,
        scaffoldBg: AppColors.lightBg,
        onBg: const Color(0xFF241F1A),
        surface: Colors.white,
      );

  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        scaffoldBg: AppColors.darkBg,
        onBg: const Color(0xFFF2EDE6),
        surface: const Color(0xFF241F1A),
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color scaffoldBg,
    required Color onBg,
    required Color surface,
  }) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: AppColors.gold,
      onPrimary: Colors.black,
      secondary: AppColors.gold,
      onSecondary: Colors.black,
      error: AppColors.danger,
      onError: Colors.white,
      surface: surface,
      onSurface: onBg,
      tertiary: AppColors.info,
      onTertiary: Colors.white,
    );

    final textTheme = TextTheme(
      headlineLarge: TextStyle(
          fontFamily: headingFont, fontSize: 32, color: onBg),
      headlineMedium: TextStyle(
          fontFamily: headingFont, fontSize: 26, color: onBg),
      headlineSmall: TextStyle(
          fontFamily: headingFont, fontSize: 20, color: onBg),
      titleLarge: TextStyle(
          fontFamily: bodyFont,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: onBg),
      titleMedium: TextStyle(
          fontFamily: bodyFont,
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: onBg),
      bodyLarge: TextStyle(fontFamily: bodyFont, fontSize: 16, color: onBg),
      bodyMedium: TextStyle(fontFamily: bodyFont, fontSize: 14, color: onBg),
      bodySmall: TextStyle(
          fontFamily: bodyFont,
          fontSize: 12,
          color: onBg.withValues(alpha: 0.7)),
      labelLarge: TextStyle(
          fontFamily: bodyFont,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: onBg),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      fontFamily: bodyFont,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: onBg,
        elevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: headingFont,
          fontSize: 22,
          color: onBg,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.gold,
        foregroundColor: Colors.black,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: onBg.withValues(alpha: 0.15)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: onBg.withValues(alpha: 0.15)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: TextStyle(
            fontFamily: bodyFont,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: AppColors.gold,
        unselectedItemColor: onBg.withValues(alpha: 0.5),
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}
