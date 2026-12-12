/// Build-time configuration, read from the `.env` file passed to Flutter:
///
///   flutter run --dart-define-from-file=.env
///   flutter build apk --release --dart-define-from-file=.env
///
/// Copy `.env.example` to `.env` and fill in the values. `.env` is git-ignored.
/// Values are compiled into the app, so use a dedicated sender mailbox.
class AppEnv {
  AppEnv._();

  static const smtpHost = String.fromEnvironment('SMTP_HOST');
  static const smtpPort = int.fromEnvironment('SMTP_PORT', defaultValue: 465);

  /// true = implicit TLS (usually port 465); false = STARTTLS (usually 587).
  static const smtpSsl = bool.fromEnvironment('SMTP_SSL', defaultValue: true);
  static const smtpUsername = String.fromEnvironment('SMTP_USERNAME');
  static const smtpPassword = String.fromEnvironment('SMTP_PASSWORD');

  /// Address emails are sent from. Defaults to the SMTP username.
  static const _mailFromEmail = String.fromEnvironment('MAIL_FROM_EMAIL');
  static String get mailFromEmail =>
      _mailFromEmail.isNotEmpty ? _mailFromEmail : smtpUsername;
  static const mailFromName =
      String.fromEnvironment('MAIL_FROM_NAME', defaultValue: 'PVG App');

  /// Admin inboxes that receive Help & Support / Feedback messages (never the
  /// user). In `.env`, a list or a comma-separated string:
  ///   "ADMIN_EMAILS": ["admin1@x.com", "admin2@y.com"]
  ///   "ADMIN_EMAILS": "admin1@x.com,admin2@y.com"
  /// The older key SUPPORT_EMAILS is still read if ADMIN_EMAILS is not set.
  /// (Flutter passes a JSON list through as `[admin1@x.com, admin2@y.com]`.)
  static const _adminEmails = String.fromEnvironment('ADMIN_EMAILS');
  static const _supportEmails = String.fromEnvironment('SUPPORT_EMAILS');
  static List<String> get supportEmails {
    final list = parseEmailList(
        _adminEmails.isNotEmpty ? _adminEmails : _supportEmails);
    return list.isNotEmpty ? list : [mailFromEmail];
  }

  /// Splits a list/comma-separated value into unique, trimmed addresses,
  /// ignoring brackets and quotes.
  static List<String> parseEmailList(String raw) => raw
      .replaceAll(RegExp(r'[\[\]"\x27]'), '')
      .split(RegExp(r'[,;\s]+'))
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toSet()
      .toList();

  /// Android application id, used to build the Play Store link.
  static const androidAppId = String.fromEnvironment('ANDROID_APP_ID',
      defaultValue: 'com.pvg.app');

  /// Link shared by "Share App". Set PLAY_STORE_URL once the app is live, or
  /// leave it empty to use the standard Play Store link for [androidAppId].
  static const _playStoreUrl = String.fromEnvironment('PLAY_STORE_URL');
  static String get playStoreUrl => _playStoreUrl.isNotEmpty
      ? _playStoreUrl
      : 'https://play.google.com/store/apps/details?id=$androidAppId';

  /// Whether enough SMTP settings were provided to send email.
  static bool get emailConfigured =>
      smtpHost.isNotEmpty &&
      smtpUsername.isNotEmpty &&
      smtpPassword.isNotEmpty &&
      mailFromEmail.isNotEmpty;
}
