import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'controllers/database_providers.dart';
import 'controllers/settings_controllers.dart';
import 'data/local/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Opens the SQLite database and loads theme/locale BEFORE runApp, so the
  // very first frame already has the correct theme — no flash of the
  // wrong theme while a StateNotifierProvider's async initial read
  // resolves. Session is deliberately not resolved here — see
  // SplashScreen, which is the real "which route do we land on" gate.
  final db = AppDatabase.defaults();
  final initialSettings = await loadInitialAppSettings(db.settingsDao);

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        themeModeProvider.overrideWith(
          (ref) => ThemeModeController(initialSettings.themeMode, db.settingsDao),
        ),
        localeProvider.overrideWith(
          (ref) => LocaleController(initialSettings.locale, db.settingsDao),
        ),
      ],
      child: const ShutterBookApp(),
    ),
  );
}
