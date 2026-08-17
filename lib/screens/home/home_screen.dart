import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/dashboard_controller.dart';
import '../../controllers/order_controllers.dart';
import '../../controllers/payment_controllers.dart';
import '../../theme/app_colors.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/main_shell.dart';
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
        data: (context, stats) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Dashboard', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.25,
              children: [
                _StatCard(
                  icon: Icons.camera_alt_outlined,
                  color: AppColors.info,
                  label: "This Week's Shoots",
                  value: '${stats.thisWeeksShootsCount}',
                  onTap: () {
                    final shell =
                        context.findAncestorStateOfType<MainShellState>();
                    shell?.goToTab(3); // Calendar tab
                  },
                ),
                _StatCard(
                  icon: Icons.payments_outlined,
                  color: AppColors.warning,
                  label: 'Pending Payments',
                  value:
                      '${stats.pendingPaymentsCount} · ${stats.pendingPaymentsTotal.format()}',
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
                  icon: Icons.event_available_outlined,
                  color: AppColors.success,
                  label: "This Month's Bookings",
                  value: '${stats.thisMonthsBookingsCount}',
                ),
                _StatCard(
                  icon: Icons.trending_up,
                  color: AppColors.gold,
                  label: "This Month's Revenue",
                  value: stats.thisMonthsRevenue.format(),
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
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.15),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              Text(value,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontSize: 18)),
              const SizedBox(height: 2),
              Text(label,
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}
