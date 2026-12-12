import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/billing_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common/app_button.dart';

class UpgradeProScreen extends ConsumerStatefulWidget {
  const UpgradeProScreen({super.key});

  @override
  ConsumerState<UpgradeProScreen> createState() => _UpgradeProScreenState();
}

class _UpgradeProScreenState extends ConsumerState<UpgradeProScreen> {
  @override
  void initState() {
    super.initState();
    // Fetch the latest price from Google Play each time the screen opens.
    Future.microtask(() => ref.read(proProvider.notifier).refresh());
  }

  void _showMessage(String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK')),
        ],
      ),
    );
  }

  /// Only what the app really provides. Pro's difference is unlimited
  /// bookings; the rest is included in every plan.
  static const _benefits = <(IconData, String, String)>[
    (
      Icons.all_inclusive,
      'Unlimited Bookings',
      'No booking limit for as long as your plan is active. '
          'The free plan includes $kFreeBookingLimit bookings.'
    ),
    (
      Icons.picture_as_pdf_outlined,
      'PDF Invoices on WhatsApp',
      'Create PDF invoices and send them to clients on WhatsApp.'
    ),
    (
      Icons.payments_outlined,
      'Payments & Balances',
      'Record advances and payments, and track what is still due.'
    ),
    (
      Icons.dashboard_outlined,
      'Dashboard & Calendar',
      'See bookings, earnings and pending amounts at a glance.'
    ),
    (
      Icons.folder_copy_outlined,
      'Backup & Transfer',
      'Export your data and move it to a new phone.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pro = ref.watch(proProvider);
    ref.listen<ProState>(proProvider, (prev, next) {
      if (next.error != null && next.error != prev?.error) {
        _showMessage('Purchase Failed', next.error!);
        ref.read(proProvider.notifier).clearError();
      } else if (next.isPro && prev?.isPro == false) {
        _showMessage('Welcome to Pro', 'Your Pro upgrade is now active.');
      }
    });

    final String footer;
    if (pro.isPro) {
      footer = 'Pro is active on this Google account.';
    } else if (pro.priceLabel != null) {
      footer = '${pro.priceLabel} · Billed through Google Play';
    } else if (pro.loading) {
      footer = 'Loading price…';
    } else {
      footer = 'Pricing is unavailable right now.';
    }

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
                      backgroundColor: AppColors.tintOf(context),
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
            label: pro.isPro ? 'Pro Active' : 'Upgrade to Pro',
            icon: Icons.workspace_premium,
            loading: pro.purchasing,
            onPressed:
                pro.isPro ? null : () => ref.read(proProvider.notifier).buy(),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(footer,
                textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
