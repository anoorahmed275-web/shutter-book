import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers/settings_provider.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/connectivity_gate.dart';

class ShutterBookApp extends ConsumerWidget {
  const ShutterBookApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'PVG App',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      // Online-only: the gate blocks the app with an attractive "no connection"
      // page until the backend is reachable.
      home: const ConnectivityGate(child: SplashScreen()),
    );
  }
}
