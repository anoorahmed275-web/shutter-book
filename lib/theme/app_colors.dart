/// Legacy re-export. The real `AppColors` class now lives in
/// `app_tokens.dart` — the single colour source of truth (Phase 3). This
/// file exists only so screens Phase 3 didn't restyle (Pipeline, Customers,
/// Calendar, New Booking Form, Login, Register, Forgot Password) keep
/// compiling against their existing `import '.../theme/app_colors.dart'`
/// without any changes. Phase 4/5 should switch those imports to
/// `app_tokens.dart` directly and delete this file.
library;

export 'app_tokens.dart' show AppColors;
