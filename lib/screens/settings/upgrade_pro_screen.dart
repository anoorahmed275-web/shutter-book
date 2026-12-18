import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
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

  /// Opens the Play Store subscription page for Pro; cancelling or changing
  /// the plan happens there.
  Future<void> _manageSubscription() async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.parse('https://play.google.com/store/account/subscriptions'
        '?sku=$kProProductId&package=com.pvg.app');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Could not open Google Play')));
    }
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
          if (!pro.isPro && pro.options.length > 1) ...[
            const SizedBox(height: 24),
            Text('Choose your plan', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            ...pro.options.map((o) => _PlanTile(
                  option: o,
                  selected: o.basePlanId == pro.selected?.basePlanId,
                  onTap: () =>
                      ref.read(proProvider.notifier).select(o.basePlanId),
                )),
          ],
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
          if (pro.isPro)
            Center(
              child: TextButton(
                onPressed: _manageSubscription,
                child: const Text('Manage subscription'),
              ),
            ),
        ],
      ),
    );
  }
}

/// One selectable Pro plan: title, live Play price and, for longer plans,
/// the saving vs paying monthly.
class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final ProOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        color: selected ? AppColors.tintOf(context) : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? AppColors.primary : theme.dividerColor,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(option.title, style: theme.textTheme.titleMedium),
                      Text(option.priceLabel,
                          style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                if (option.savingPercent > 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Save ${option.savingPercent}%',
                      style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
