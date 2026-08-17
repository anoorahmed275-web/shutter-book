import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/daos/settings_dao.dart';
import 'database_providers.dart';

/// Key constants for the device-local `settings` table — replaces the
/// three loose Hive keys in `lib/providers/settings_provider.dart`
/// (`isDark`, `locale`, `activeUserId`). Same three keys, same meanings;
/// values are now TEXT-encoded since the table is a plain key/value store.
class SettingsKeys {
  SettingsKeys._();
  static const String isDark = 'isDark';
  static const String locale = 'locale';
  static const String activeUserId = 'activeUserId';
}

/// Reads the persisted values needed before the first frame — theme and
/// locale, so `main()` can resolve them before `runApp` and avoid any
/// flash of the wrong theme (Step 2). Session is deliberately NOT read
/// here: it's resolved by SplashScreen's own async gate instead, since it
/// doesn't affect what MaterialApp paints before Splash makes its routing
/// decision.
class InitialAppSettings {
  const InitialAppSettings({required this.themeMode, required this.locale});
  final ThemeMode themeMode;
  final Locale locale;
}

Future<InitialAppSettings> loadInitialAppSettings(SettingsDao dao) async {
  final isDarkValue = await dao.getValue(SettingsKeys.isDark);
  final localeValue = await dao.getValue(SettingsKeys.locale);
  return InitialAppSettings(
    themeMode: isDarkValue == 'true' ? ThemeMode.dark : ThemeMode.light,
    locale: Locale(localeValue ?? 'en'),
  );
}

/// Replaces `ThemeModeNotifier` (`lib/providers/settings_provider.dart:9-27`).
/// `main()` overrides this provider's initial value with the one loaded by
/// [loadInitialAppSettings] before `runApp` — see `lib/main.dart`.
class ThemeModeController extends StateNotifier<ThemeMode> {
  ThemeModeController(super.initial, this._dao);
  final SettingsDao _dao;

  void toggle() => set(state == ThemeMode.light ? ThemeMode.dark : ThemeMode.light);

  void set(ThemeMode mode) {
    state = mode;
    _dao.setValue(SettingsKeys.isDark, (mode == ThemeMode.dark).toString());
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeController, ThemeMode>((ref) {
  return ThemeModeController(ThemeMode.light, ref.watch(appDatabaseProvider).settingsDao);
});

/// Replaces `LocaleNotifier` (`lib/providers/settings_provider.dart:34-45`).
/// `main()` overrides this provider's initial value the same way as theme.
class LocaleController extends StateNotifier<Locale> {
  LocaleController(super.initial, this._dao);
  final SettingsDao _dao;

  void setLocale(Locale locale) {
    state = locale;
    _dao.setValue(SettingsKeys.locale, locale.languageCode);
  }
}

final localeProvider = StateNotifierProvider<LocaleController, Locale>((ref) {
  return LocaleController(const Locale('en'), ref.watch(appDatabaseProvider).settingsDao);
});

/// Replaces `SessionNotifier` (`lib/providers/settings_provider.dart:49-62`).
/// Starts `null` ("not yet known"); SplashScreen resolves the real value
/// via [restore] as part of its async gate (Step 2) before anything else
/// reads this provider.
class SessionController extends StateNotifier<String?> {
  SessionController(this._dao) : super(null);
  final SettingsDao _dao;

  /// Called once by SplashScreen after loading the persisted session —
  /// sets in-memory state without re-persisting the value it just read.
  void restore(String? userId) => state = userId;

  void login(String userId) {
    state = userId;
    _dao.setValue(SettingsKeys.activeUserId, userId);
  }

  void logout() {
    state = null;
    _dao.deleteValue(SettingsKeys.activeUserId);
  }
}

final sessionProvider = StateNotifierProvider<SessionController, String?>((ref) {
  return SessionController(ref.watch(appDatabaseProvider).settingsDao);
});
