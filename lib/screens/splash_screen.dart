import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/settings_provider.dart';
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
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    final activeUserId = ref.read(sessionProvider);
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
            CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.white,
              child: Icon(Icons.camera_alt_rounded,
                  color: AppColors.primary, size: 40),
            ),
            SizedBox(height: 18),
            Text(
              'ShutterBook',
              style: TextStyle(
                fontFamily: 'DMSerifDisplay',
                fontSize: 30,
                color: AppColors.white,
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
