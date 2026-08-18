/// The single source of truth for every colour, spacing value, radius,
/// shadow, and duration in the app. Nothing else in `lib/screens/` or
/// `lib/widgets/` may declare a raw `Color(0x...)`, a hardcoded padding
/// number, or a hardcoded radius — everything routes through here.
/// Changing one line in this file changes the whole app.
library;

import 'package:flutter/material.dart';

/// Brand, surface, background, text, border, and semantic colours.
///
/// Light and dark are separate named fields (not a runtime lookup) so
/// every value stays a compile-time `const` — `AppTheme` picks the right
/// set per `Brightness` when it builds `ThemeData`.
class AppColors {
  AppColors._();

  /// The one confident accent — primary actions and active states only,
  /// never a general-purpose fill colour. Same value in both themes; a
  /// rich indigo reads clearly on both a light warm-grey and a near-black
  /// background.
  static const Color brand = Color(0xFF4F46E5);

  // --- Backgrounds — the page, NOT the cards on it ---
  /// Very light warm grey — deliberately not pure white, so white cards
  /// have something to sit on top of.
  static const Color backgroundLight = Color(0xFFF7F6F3);

  /// Genuinely dark, not grey.
  static const Color backgroundDark = Color(0xFF121214);

  // --- Surfaces — cards, sheets, dialogs ---
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF1C1C1F);

  // --- Text — three levels, real contrast between them ---
  static const Color textPrimaryLight = Color(0xFF17171A);
  static const Color textSecondaryLight = Color(0xFF63636B);
  static const Color textTertiaryLight = Color(0xFF9A9AA2);

  static const Color textPrimaryDark = Color(0xFFF2F2F3);
  static const Color textSecondaryDark = Color(0xFFA6A6AC);
  static const Color textTertiaryDark = Color(0xFF6E6E76);

  // --- Borders — thin and subtle; used sparingly (inputs, dividers-as-hairlines) ---
  static const Color borderLight = Color(0xFFE7E6E9);
  static const Color borderDark = Color(0xFF2A2A2E);

  // --- Semantic — base hues. Tonal pill backgrounds are DERIVED from
  // these via alpha at the point of use (see StatusPill), never a second
  // hardcoded hex, so there's still exactly one number per status colour. ---
  static const Color success = Color(0xFF2F9E64);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFDC2626);
  static const Color info = Color(0xFF0891B2);

  /// Event-type tag colours — Pipeline cards, Calendar chips, Customers
  /// tags, New Booking form chips. Not part of the core token spec, but
  /// it's colour data, so it lives here rather than a second file.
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

  // --- Legacy aliases ---
  // Phase 3 only restyled the Dashboard, header, and bottom nav. Pipeline,
  // Customers, Calendar, New Booking Form, Login, Register, and Forgot
  // Password still reference these old names from the pre-token theme.
  // Values now originate from the fields above (this file stays the only
  // source of truth); Phase 4/5 should migrate those screens to the new
  // field names directly and these three lines can be deleted then.
  static const Color gold = brand;
  static const Color darkBg = backgroundDark;
  static const Color lightBg = backgroundLight;
}

/// 4 / 8 / 12 / 16 / 20 / 24 / 32 / 48 — use with [Gap] instead of
/// `SizedBox`, and in `EdgeInsets` instead of a bare number.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 48;
}

/// Corner radii. `button` is a named exception for [AppButton] specifically
/// (52pt-tall buttons read better at 14 than at the nearest scale step),
/// kept here rather than hardcoded in the widget so it's still one number
/// in one place.
class AppRadius {
  AppRadius._();

  static const double sm = 10;
  static const double md = 16;
  static const double lg = 20;
  static const double pill = 999;
  static const double button = 14;
}

/// Soft, diffused card shadows — large blur, low opacity, small
/// y-offset. No hard Material elevation anywhere in the app.
class AppShadows {
  AppShadows._();

  static const List<BoxShadow> soft = [
    BoxShadow(color: Color(0x14000000), blurRadius: 24, offset: Offset(0, 8)),
  ];

  static const List<BoxShadow> medium = [
    BoxShadow(color: Color(0x1F000000), blurRadius: 32, offset: Offset(0, 14)),
  ];
}

/// Animation durations — entrance transitions and micro-interactions.
class AppDurations {
  AppDurations._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
}
