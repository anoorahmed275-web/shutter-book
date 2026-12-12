import 'package:flutter/material.dart';

/// Central palette for PVG App.
///
/// Brand identity is **Purple + White**. Purple stays the constant accent in
/// both light and dark mode; surfaces/backgrounds flip around it.
///
/// Change the brand colour here in ONE place and the whole app follows.
class AppColors {
  AppColors._();

  // --- Brand ---
  static const Color primary = Color(0xFF6C4AB6);
  static const Color primaryDark = Color(0xFF4B2E83);
  static const Color primaryLight = Color(0xFFEEE8FA);

  /// Dark-theme counterpart of [primaryLight]: a deep purple tint, so purple
  /// icons stay visible and default (light) text on it stays readable.
  static const Color primaryLightDark = Color(0xFF2E2442);

  /// [primaryLight] in light mode, [primaryLightDark] in dark mode.
  static Color tintOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? primaryLightDark
          : primaryLight;
  static const Color white = Color(0xFFFFFFFF);

  // --- Light surfaces ---
  static const Color background = Color(0xFFF7F6FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1F1B24);
  static const Color textSecondary = Color(0xFF6F6878);

  // --- Dark surfaces (brand purple stays consistent) ---
  static const Color backgroundDark = Color(0xFF141019);
  static const Color surfaceDark = Color(0xFF20182B);
  static const Color textPrimaryDark = Color(0xFFF3F0F7);
  static const Color textSecondaryDark = Color(0xFFB6AEC4);

  // --- Semantic ---
  static const Color success = Color(0xFF2EAF62);
  static const Color danger = Color(0xFFD64545);
  static const Color warning = Color(0xFFE5A928);
  static const Color info = Color(0xFF4285D4);

  // Neutral divider/border tint.
  static const Color border = Color(0xFFE7E2EF);

  /// Default category → colour seeds. These are only used to seed the
  /// Hive-backed category store on first run and as a fallback. Live category
  /// colours come from `categoryProvider`, never from here directly in the UI.
  static const Map<String, Color> defaultCategoryColors = {
    // Listed in the order categories are shown everywhere in the app.
    'Mehandi': success,
    'Haldi': warning,
    'Wedding': primary,
    'Reception': info,
    'Pre-Wedding': Color(0xFF9C5FC9),
    'Birthday': Color(0xFFE0879C),
    'Other': Color(0xFF7A7466),
  };

  /// Fallback lookup when a category has no configured colour.
  static Color forCategoryFallback(String name) =>
      defaultCategoryColors[name] ?? defaultCategoryColors['Other']!;
}
