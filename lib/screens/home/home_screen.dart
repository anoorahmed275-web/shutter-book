import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../providers/dashboard_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/main_shell.dart';
import '../customers/customers_screen.dart';

final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(dashboardStatsProvider);

    return SafeArea(
      child: ListView(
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
                    '${stats.pendingPaymentsCount} · ${_currency.format(stats.pendingPaymentsTotal)}',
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
                value: _currency.format(stats.thisMonthsRevenue),
              ),
            ],
          ),
        ],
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
