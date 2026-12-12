/// Shared input checks for the auth, profile, booking and customer forms.
/// Each returns an error message, or null when the value is valid.
class Validators {
  Validators._();

  static final _emailRegex =
      RegExp(r'^[\w.+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$');

  static bool isEmail(String v) => _emailRegex.hasMatch(v.trim());

  static String? email(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'This field is required';
    if (!isEmail(s)) return 'Enter a valid email';
    return null;
  }

  /// Digits only, ignoring spaces, dashes, brackets and a leading +.
  static String digitsOf(String v) => v.replaceAll(RegExp(r'[^0-9]'), '');

  /// Allows only phone characters, and 10–15 digits (10 = local Indian number,
  /// longer = with country code).
  static bool isPhone(String v) {
    final s = v.trim();
    if (!RegExp(r'^\+?[0-9\s\-()]+$').hasMatch(s)) return false;
    final n = digitsOf(s).length;
    return n >= 10 && n <= 15;
  }

  static String? phone(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'This field is required';
    if (!isPhone(s)) return 'Enter a valid phone number';
    return null;
  }

  static const minPasswordLength = 8;

  static String? password(String? v) {
    final s = v ?? '';
    if (s.isEmpty) return 'This field is required';
    if (s.length < minPasswordLength) {
      return 'Password must be at least $minPasswordLength characters';
    }
    return null;
  }

  /// Two numbers are the same phone if their last 10 digits match
  /// (so "+91 98765 43210" and "9876543210" are treated as one).
  static bool samePhone(String a, String b) {
    final da = digitsOf(a), db = digitsOf(b);
    if (da.isEmpty || db.isEmpty) return false;
    String tail(String d) => d.length > 10 ? d.substring(d.length - 10) : d;
    return tail(da) == tail(db);
  }
}
