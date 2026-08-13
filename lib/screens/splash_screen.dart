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
    await Future.delayed(const Duration(milliseconds: 500));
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
      backgroundColor: AppColors.darkBg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: AppColors.gold,
              child: Icon(Icons.camera_alt_rounded,
                  color: Colors.black, size: 36),
            ),
            SizedBox(height: 16),
            Text(
              'ShutterBook',
              style: TextStyle(
                fontFamily: 'DMSerifDisplay',
                fontSize: 28,
                color: Color(0xFFF2EDE6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
