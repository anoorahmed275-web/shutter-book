import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'hive_boxes.dart';

Box get _settingsBox => Hive.box(HiveBoxes.settings);

/// Persisted theme mode (light/dark). Defaults to light.
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier()
      : super(
          _settingsBox.get('isDark', defaultValue: false) == true
              ? ThemeMode.dark
              : ThemeMode.light,
        );

  void toggle() {
    final isDark = state == ThemeMode.light;
    state = isDark ? ThemeMode.dark : ThemeMode.light;
    _settingsBox.put('isDark', isDark);
  }

  void set(ThemeMode mode) {
    state = mode;
    _settingsBox.put('isDark', mode == ThemeMode.dark);
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>(
        (ref) => ThemeModeNotifier());

/// Persisted locale — English or Kannada only, per spec.
class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier()
      : super(Locale(_settingsBox.get('locale', defaultValue: 'en')));

  void setLocale(Locale locale) {
    state = locale;
    _settingsBox.put('locale', locale.languageCode);
  }
}

final localeProvider =
    StateNotifierProvider<LocaleNotifier, Locale>((ref) => LocaleNotifier());

/// Active session — holds the logged-in user's id, or null if logged out.
/// Checked by the Splash screen to decide Home vs Login.
class SessionNotifier extends StateNotifier<String?> {
  SessionNotifier()
      : super(_settingsBox.get('activeUserId') as String?);

  void login(String userId) {
    state = userId;
    _settingsBox.put('activeUserId', userId);
  }

  void logout() {
    state = null;
    _settingsBox.delete('activeUserId');
  }
}

final sessionProvider =
    StateNotifierProvider<SessionNotifier, String?>((ref) => SessionNotifier());
