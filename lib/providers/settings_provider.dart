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

/// Whether reminder notifications are enabled. Defaults to on.
class NotificationsEnabledNotifier extends StateNotifier<bool> {
  NotificationsEnabledNotifier()
      : super(_settingsBox.get('notifyEnabled', defaultValue: true) as bool);

  void set(bool value) {
    state = value;
    _settingsBox.put('notifyEnabled', value);
  }
}

final notificationsEnabledProvider =
    StateNotifierProvider<NotificationsEnabledNotifier, bool>(
        (ref) => NotificationsEnabledNotifier());

/// Ids of reminders the user has dismissed, persisted so they stay hidden.
class DismissedRemindersNotifier extends StateNotifier<Set<String>> {
  DismissedRemindersNotifier()
      : super((_settingsBox.get('dismissedReminders', defaultValue: <String>[])
                as List)
            .cast<String>()
            .toSet());

  void dismiss(String id) {
    state = {...state, id};
    _settingsBox.put('dismissedReminders', state.toList());
  }
}

final dismissedRemindersProvider =
    StateNotifierProvider<DismissedRemindersNotifier, Set<String>>(
        (ref) => DismissedRemindersNotifier());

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
