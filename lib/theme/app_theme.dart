import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_radius.dart';

/// Builds the single light + dark [ThemeData] for the whole app. Every screen
/// pulls colours, typography, button/card/input styling from here — nothing is
/// styled ad-hoc per screen.
class AppTheme {
  AppTheme._();

  // Named font families. No custom fonts are bundled yet, so these fall back to
  // the platform default gracefully; swapping in bundled fonts later is a
  // one-line change in pubspec.
  static const String headingFont = 'DMSerifDisplay';
  static const String bodyFont = 'DMSans';

  static ThemeData light() => _build(
        brightness: Brightness.light,
        scaffoldBg: AppColors.background,
        onBg: AppColors.textPrimary,
        onBgMuted: AppColors.textSecondary,
        surface: AppColors.surface,
      );

  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        scaffoldBg: AppColors.backgroundDark,
        onBg: AppColors.textPrimaryDark,
        onBgMuted: AppColors.textSecondaryDark,
        surface: AppColors.surfaceDark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color scaffoldBg,
    required Color onBg,
    required Color onBgMuted,
    required Color surface,
  }) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: AppColors.primary,
      onPrimary: AppColors.white,
      primaryContainer: brightness == Brightness.light
          ? AppColors.primaryLight
          : AppColors.primaryLightDark,
      onPrimaryContainer: brightness == Brightness.light
          ? AppColors.primaryDark
          : AppColors.primaryLight,
      secondary: AppColors.primaryDark,
      onSecondary: AppColors.white,
      error: AppColors.danger,
      onError: AppColors.white,
      surface: surface,
      onSurface: onBg,
      surfaceContainerHighest:
          brightness == Brightness.light ? AppColors.primaryLight : surface,
      onSurfaceVariant: onBgMuted,
      tertiary: AppColors.info,
      onTertiary: AppColors.white,
      outline: brightness == Brightness.light
          ? AppColors.border
          : onBg.withValues(alpha: 0.16),
    );

    final textTheme = TextTheme(
      headlineLarge:
          TextStyle(fontFamily: headingFont, fontSize: 32, color: onBg),
      headlineMedium:
          TextStyle(fontFamily: headingFont, fontSize: 26, color: onBg),
      headlineSmall:
          TextStyle(fontFamily: headingFont, fontSize: 20, color: onBg),
      titleLarge: TextStyle(
          fontFamily: bodyFont,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: onBg),
      titleMedium: TextStyle(
          fontFamily: bodyFont,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: onBg),
      bodyLarge: TextStyle(fontFamily: bodyFont, fontSize: 16, color: onBg),
      bodyMedium: TextStyle(fontFamily: bodyFont, fontSize: 14, color: onBg),
      bodySmall:
          TextStyle(fontFamily: bodyFont, fontSize: 12, color: onBgMuted),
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
        backgroundColor: surface,
        foregroundColor: onBg,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        titleTextStyle: TextStyle(
          fontFamily: headingFont,
          fontSize: 22,
          color: onBg,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shadowColor: AppColors.primaryDark.withValues(alpha: 0.10),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: colorScheme.outline, width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
      ),
      dividerTheme: DividerThemeData(color: colorScheme.outline, thickness: 1),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        side: BorderSide(color: colorScheme.outline),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brightness == Brightness.light
            ? AppColors.white
            : surface.withValues(alpha: 0.6),
        border: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: AppColors.primary, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.4),
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 18),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: const TextStyle(
            fontFamily: bodyFont,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.primary),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryDark,
        contentTextStyle: TextStyle(color: AppColors.white),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: onBgMuted,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}
