import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/settings_provider.dart';
import '../../theme/app_colors.dart';
import '../auth/login_screen.dart';
import 'category_config_screen.dart';
import 'feedback_screen.dart';
import 'notifications_screen.dart';
import 'privacy_policy_screen.dart';
import 'upgrade_pro_screen.dart';

const _shareMessage =
    'Check out ShutterBook — Photography Studio Management App.';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const SizedBox(height: 8),
          _tile(context,
              icon: Icons.workspace_premium_outlined,
              title: 'Upgrade to Pro',
              subtitle: 'Unlock premium studio features',
              highlight: true,
              onTap: () => _push(context, const UpgradeProScreen())),

          _sectionLabel(context, 'Appearance'),
          _tile(context,
              icon: Icons.palette_outlined,
              title: 'Theme',
              subtitle: themeMode == ThemeMode.dark ? 'Dark' : 'Light',
              onTap: () => _showThemeDialog(context, ref, themeMode)),
          _tile(context,
              icon: Icons.language,
              title: 'Language',
              subtitle: locale.languageCode == 'kn' ? 'ಕನ್ನಡ (Kannada)' : 'English',
              onTap: () => _showLanguageDialog(context, ref, locale)),

          _sectionLabel(context, 'Studio'),
          _tile(context,
              icon: Icons.category_outlined,
              title: 'Category Configuration',
              subtitle: 'Manage event types & colours',
              onTap: () => _push(context, const CategoryConfigScreen())),
          _tile(context,
              icon: Icons.notifications_outlined,
              title: 'Notifications',
              subtitle: 'Reminders & alerts',
              onTap: () => _push(context, const NotificationsScreen())),

          _sectionLabel(context, 'More'),
          _tile(context,
              icon: Icons.ios_share,
              title: 'Share App',
              onTap: () => _shareApp(context)),
          _tile(context,
              icon: Icons.help_outline,
              title: 'Help & Support',
              onTap: () => _push(
                  context, const FeedbackScreen(title: 'Help & Support'))),
          _tile(context,
              icon: Icons.rate_review_outlined,
              title: 'Feedback',
              onTap: () =>
                  _push(context, const FeedbackScreen(title: 'Feedback'))),
          _tile(context,
              icon: Icons.privacy_tip_outlined,
              title: 'Privacy Policy',
              onTap: () => _push(context, const PrivacyPolicyScreen())),

          const Divider(height: 24),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.danger),
            title: const Text('Logout',
                style: TextStyle(
                    color: AppColors.danger, fontWeight: FontWeight.w600)),
            onTap: () => _confirmLogout(context, ref),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _push(BuildContext context, Widget screen) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => screen));

  Widget _tile(BuildContext context,
      {required IconData icon,
      required String title,
      String? subtitle,
      bool highlight = false,
      required VoidCallback onTap}) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: highlight
            ? AppColors.primary
            : AppColors.primaryLight,
        child: Icon(icon,
            color: highlight ? AppColors.white : AppColors.primary, size: 20),
      ),
      title: Text(title,
          style: TextStyle(
              fontWeight: highlight ? FontWeight.w700 : FontWeight.w500)),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  Widget _sectionLabel(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.5)),
      );

  void _showThemeDialog(
      BuildContext context, WidgetRef ref, ThemeMode current) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Theme'),
        children: [
          for (final mode in [ThemeMode.light, ThemeMode.dark])
            RadioListTile<ThemeMode>(
              title: Text(mode == ThemeMode.dark ? 'Dark' : 'Light'),
              value: mode,
              // ignore: deprecated_member_use
              groupValue: current,
              // ignore: deprecated_member_use
              onChanged: (v) {
                ref.read(themeModeProvider.notifier).set(v!);
                Navigator.of(ctx).pop();
              },
            ),
        ],
      ),
    );
  }

  void _showLanguageDialog(
      BuildContext context, WidgetRef ref, Locale current) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Language'),
        children: [
          for (final entry in const {'en': 'English', 'kn': 'ಕನ್ನಡ (Kannada)'}.entries)
            RadioListTile<String>(
              title: Text(entry.value),
              value: entry.key,
              // ignore: deprecated_member_use
              groupValue: current.languageCode,
              // ignore: deprecated_member_use
              onChanged: (v) {
                ref.read(localeProvider.notifier).setLocale(Locale(v!));
                Navigator.of(ctx).pop();
              },
            ),
        ],
      ),
    );
  }

  Future<void> _shareApp(BuildContext context) async {
    // Offline prototype: no share_plus dependency, so we copy the invite text
    // to the clipboard and confirm. Swap in a native share sheet in production.
    await Clipboard.setData(const ClipboardData(text: _shareMessage));
    if (!context.mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Share App'),
        content: const Text(
            '$_shareMessage\n\nThe invite text has been copied to your clipboard.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Done')),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(sessionProvider.notifier).logout();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}
