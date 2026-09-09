import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common/app_button.dart';

class UpgradeProScreen extends StatelessWidget {
  const UpgradeProScreen({super.key});

  static const _benefits = <(IconData, String, String)>[
    (
      Icons.cloud_done_outlined,
      'Cloud Backup & Sync',
      'Keep your studio data safe and access it from any device.'
    ),
    (
      Icons.picture_as_pdf_outlined,
      'Invoices & Reports',
      'Generate professional invoices and revenue reports.'
    ),
    (
      Icons.groups_outlined,
      'Team Access',
      'Invite assistants and editors with role-based access.'
    ),
    (
      Icons.sms_outlined,
      'Automated Reminders',
      'Send booking and payment reminders to clients automatically.'
    ),
    (
      Icons.palette_outlined,
      'Advanced Branding',
      'Custom logo, colours and client-facing galleries.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Upgrade to Pro')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: AppColors.white,
                  child: Icon(Icons.workspace_premium,
                      color: AppColors.primary, size: 34),
                ),
                SizedBox(height: 12),
                Text('PVG App Pro',
                    style: TextStyle(
                        color: AppColors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w700)),
                SizedBox(height: 4),
                Text('Everything you need to run a busy studio',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.primaryLight)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('What you get', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          ..._benefits.map((b) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.primaryLight,
                      child: Icon(b.$1, color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.$2, style: theme.textTheme.titleMedium),
                          Text(b.$3, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 24),
          AppButton(
            label: 'Upgrade to Pro',
            icon: Icons.workspace_premium,
            onPressed: () => showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Coming Soon'),
                content: const Text(
                    'Pro subscription will be available in the production version.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('OK')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text('No payment is taken in this prototype.',
                style: theme.textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
