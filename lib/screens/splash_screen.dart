import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_config_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/sync_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common/app_logo.dart';
import '../widgets/main_shell.dart';
import 'auth/login_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _route());
  }

  Future<void> _route() async {
    await Future.delayed(const Duration(milliseconds: 1200));
    final activeUserId = ref.read(sessionProvider);
    // If a session is already stored, refresh the owner's data before entering.
    if (activeUserId != null) {
      await syncAllData(ref);
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) =>
            activeUserId != null ? const MainShell() : const LoginScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Branding (name/logo/tagline) is loaded from the backend and cached, so it
    // shows here even on first paint / offline.
    final branding = ref.watch(appConfigProvider);
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.all(Radius.circular(28)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: AppLogo(
                    bytes: branding.logoBytes,
                    size: 160,
                    borderRadius: const BorderRadius.all(Radius.circular(20)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              branding.appName,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              branding.tagline,
              style: const TextStyle(color: AppColors.primaryLight, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
