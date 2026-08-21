import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/dashboard_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../utils/format.dart';
import '../../widgets/main_shell.dart';
import '../customers/customers_screen.dart';
import '../orders/orders_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(dashboardStatsProvider);
    final theme = Theme.of(context);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Dashboard', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text('Your studio at a glance', style: theme.textTheme.bodySmall),
          const SizedBox(height: 16),

          // Today's Orders — full-width highlight card.
          _HighlightCard(
            icon: Icons.today_outlined,
            label: "Today's Orders",
            value: '${stats.todaysOrdersCount}',
            supporting: stats.todaysOrdersCount == 1
                ? '1 booking scheduled today'
                : '${stats.todaysOrdersCount} bookings scheduled today',
            onTap: () =>
                context.findAncestorStateOfType<MainShellState>()?.goToTab(0),
          ),
          const SizedBox(height: 12),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.2,
            children: [
              _StatCard(
                icon: Icons.camera_alt_outlined,
                color: AppColors.info,
                label: "This Week's Shoots",
                value: '${stats.thisWeeksShootsCount}',
                onTap: () => context
                    .findAncestorStateOfType<MainShellState>()
                    ?.goToTab(0),
              ),
              _StatCard(
                icon: Icons.payments_outlined,
                color: AppColors.warning,
                label: 'Pending Payments',
                value:
                    '${stats.pendingPaymentsCount} · ${Fmt.money(stats.pendingPaymentsTotal)}',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const OrdersScreen(onlyWithBalance: true),
                  ),
                ),
              ),
              _StatCard(
                icon: Icons.event_available_outlined,
                color: AppColors.success,
                label: "This Month's Bookings",
                value: '${stats.thisMonthsBookingsCount}',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const OrdersScreen()),
                ),
              ),
              _StatCard(
                icon: Icons.trending_up,
                color: AppColors.primary,
                label: "This Month's Revenue",
                value: Fmt.money(stats.thisMonthsRevenue),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const CustomersScreen()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HighlightCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String supporting;
  final VoidCallback? onTap;

  const _HighlightCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.supporting,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: AppRadius.lgAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lgAll,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.white.withValues(alpha: 0.2),
                child: Icon(icon, color: AppColors.white, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: const TextStyle(
                            color: AppColors.primaryLight, fontSize: 13)),
                    const SizedBox(height: 2),
                    Text(value,
                        style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w700)),
                    Text(supporting,
                        style: const TextStyle(
                            color: AppColors.primaryLight, fontSize: 12)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.primaryLight),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _StatCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: AppRadius.lgAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lgAll,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.15),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              Text(value,
                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 18)),
              const SizedBox(height: 2),
              Text(label,
                  style: theme.textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}
