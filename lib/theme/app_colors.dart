import 'package:flutter/material.dart';

/// Central palette for ShutterBook. Gold stays the constant accent in
/// both light and dark mode; everything else flips around it.
class AppColors {
  AppColors._();

  static const Color gold = Color(0xFFC9972A);
  static const Color darkBg = Color(0xFF1A1612);
  static const Color lightBg = Color(0xFFF7F3EE);

  static const Color success = Color(0xFF3F8F5F);
  static const Color danger = Color(0xFFC24141);
  static const Color warning = Color(0xFFD98E2C);
  static const Color info = Color(0xFF3B7EA6);

  // Event-type tag colors — used on Pipeline cards and Calendar chips.
  static const Map<String, Color> eventTypeColors = {
    'Wedding': Color(0xFFB8455C),
    'Reception': Color(0xFF9C5FC9),
    'Engagement': Color(0xFFD98E2C),
    'Birthday': Color(0xFF3B9E7C),
    'Maternity': Color(0xFFE0879C),
    'Corporate': Color(0xFF3B7EA6),
    'Other': Color(0xFF7A7466),
  };

  static Color forEventType(String type) =>
      eventTypeColors[type] ?? eventTypeColors['Other']!;
}
