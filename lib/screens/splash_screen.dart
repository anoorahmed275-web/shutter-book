import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/settings_provider.dart';
import '../providers/sync_provider.dart';
import '../theme/app_colors.dart';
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
    return const Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.all(Radius.circular(28)),
                ),
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Image(
                    image: AssetImage('assets/images/app_logo.jpg'),
                    width: 160,
                    height: 160,
                  ),
                ),
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Photography Studio Manager',
              style: TextStyle(color: AppColors.primaryLight, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
