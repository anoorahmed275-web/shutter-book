import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Policy')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Your data stays on your device',
              style: theme.textTheme.headlineSmall),
          const SizedBox(height: 16),
          _para(theme,
              'ShutterBook is currently an offline prototype. All information you enter — your studio profile, customers, bookings, payments and categories — is stored locally on this device using an on-device database (Hive).'),
          _para(theme,
              'No data is uploaded to any server. There is no account sync, no analytics, and no third-party sharing. Because everything is local, uninstalling the app or clearing its data will permanently remove your records.'),
          _para(theme,
              'Any OTP or "sync" features shown in this prototype are simulated and do not send real emails or make network calls.'),
          _para(theme,
              'When ShutterBook moves to a production release with cloud features, this policy will be updated to describe exactly what is stored and how it is protected.'),
          const SizedBox(height: 8),
          Text('Last updated: prototype build',
              style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _para(ThemeData theme, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Text(text,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
      );
}
