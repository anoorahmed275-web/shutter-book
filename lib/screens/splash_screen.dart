import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/database_providers.dart';
import '../controllers/settings_controllers.dart';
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

  /// The real "opening the local database and loading settings" gate
  /// (replaces the old cosmetic 500ms timer). The database itself is
  /// already open by the time this runs — `main()` awaits that, along
  /// with theme/locale, before `runApp` — so what's left here is
  /// genuinely reading the persisted session, which is the one thing
  /// that's fine to resolve after the first frame (it doesn't affect
  /// what MaterialApp paints, only which screen Splash routes to next).
  Future<void> _route() async {
    final settingsDao = ref.read(appDatabaseProvider).settingsDao;
    final activeUserId = await settingsDao.getValue(SettingsKeys.activeUserId);
    if (!mounted) return;
    ref.read(sessionProvider.notifier).restore(activeUserId);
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
                color: AppColors.textPrimaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
