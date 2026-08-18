import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

import '../../controllers/dashboard_controller.dart';
import '../../controllers/order_controllers.dart';
import '../../controllers/payment_controllers.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/main_shell.dart';
import '../../widgets/money_text.dart';
import '../customers/customers_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);

    return SafeArea(
      child: AsyncValueView<DashboardStats>(
        value: statsAsync,
        onRetry: () {
          ref.invalidate(ordersProvider);
          ref.invalidate(allPaymentsProvider);
        },
        skeleton: (context) => _DashboardSkeleton(),
        data: (context, stats) => ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text('Dashboard', style: Theme.of(context).textTheme.headlineMedium),
            const Gap(AppSpacing.xl),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              childAspectRatio: 1.15,
              children: [
                _StatCard(
                  index: 0,
                  icon: Icons.camera_alt_outlined,
                  color: AppColors.info,
                  label: "This Week's Shoots",
                  value: Text('${stats.thisWeeksShootsCount}'),
                  onTap: () {
                    final shell =
                        context.findAncestorStateOfType<MainShellState>();
                    shell?.goToTab(3); // Calendar tab
                  },
                ),
                _StatCard(
                  index: 1,
                  icon: Icons.payments_outlined,
                  color: AppColors.warning,
                  label: 'Pending Payments',
                  value: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MoneyText(stats.pendingPaymentsTotal, size: MoneySize.medium),
                      Text(
                        '${stats.pendingPaymentsCount} orders',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            const CustomersScreen(onlyWithBalance: true),
                      ),
                    );
                  },
                ),
                _StatCard(
                  index: 2,
                  icon: Icons.event_available_outlined,
                  color: AppColors.success,
                  label: "This Month's Bookings",
                  value: Text('${stats.thisMonthsBookingsCount}'),
                ),
                _StatCard(
                  index: 3,
                  icon: Icons.trending_up,
                  color: AppColors.brand,
                  label: "This Month's Revenue",
                  value: MoneyText(stats.thisMonthsRevenue, size: MoneySize.medium),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final int index;
  final IconData icon;
  final Color color;
  final String label;
  final Widget value;
  final VoidCallback? onTap;

  const _StatCard({
    required this.index,
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const Spacer(),
          DefaultTextStyle.merge(
            style: Theme.of(context).textTheme.titleLarge,
            child: value,
          ),
          const Gap(AppSpacing.xs),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    )
        // Subtle staggered entrance — fade + a small upward slide, each
        // card starting a little after the last. Everything finishes well
        // under 300ms so it reads as a light settle-in, not a show.
        .animate(delay: (index * 30).ms)
        .fadeIn(duration: AppDurations.fast)
        .slideY(begin: 0.08, end: 0, duration: AppDurations.fast, curve: Curves.easeOut);
  }
}

/// Matches the real 2x2 stat-card grid shape so the loading skeleton
/// doesn't jump when the real data arrives.
class _DashboardSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text('Dashboard', style: Theme.of(context).textTheme.headlineMedium),
        const Gap(AppSpacing.xl),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppSpacing.md,
          crossAxisSpacing: AppSpacing.md,
          childAspectRatio: 1.15,
          children: List.generate(
            4,
            (_) => AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Colors.black,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const Spacer(),
                  Container(width: 60, height: 20, color: Colors.black),
                  const Gap(AppSpacing.xs),
                  Container(width: 100, height: 12, color: Colors.black),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
