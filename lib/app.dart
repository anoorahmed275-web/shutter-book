import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers/settings_provider.dart';
import 'screens/splash_screen.dart';
import 'services/billing_service.dart';
import 'theme/app_theme.dart';

class PvgApp extends ConsumerWidget {
  const PvgApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    // Start Google Play Billing early so pending purchases get acknowledged.
    ref.read(proProvider);

    return MaterialApp(
      title: 'PVG App',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      // Fully on-device: no network connection is needed.
      home: const SplashScreen(),
    );
  }
}
