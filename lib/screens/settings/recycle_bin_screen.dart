import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/order.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common/app_empty_state.dart';

/// Recycle Bin — orders that were deleted are held here for 30 days, after
/// which they're purged automatically. Users can restore or permanently delete.
class RecycleBinScreen extends ConsumerWidget {
  const RecycleBinScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the live list so the bin rebuilds whenever an order is deleted,
    // restored or purged; the deleted set itself is read from the notifier.
    ref.watch(orderProvider);
    final notifier = ref.read(orderProvider.notifier);
    final deleted = notifier.deletedOrders;
    final customers = ref.watch(customerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recycle Bin'),
        actions: [
          if (deleted.isNotEmpty)
            TextButton(
              onPressed: () => _confirmEmpty(context, notifier),
              child: const Text('Empty',
                  style: TextStyle(color: AppColors.danger)),
            ),
        ],
      ),
      body: deleted.isEmpty
          ? const AppEmptyState(
              icon: Icons.delete_outline,
              title: 'Recycle Bin is empty',
              message: 'Deleted orders appear here for 30 days before they are '
                  'permanently removed.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: deleted.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final order = deleted[i];
                final name = customers.byId(order.customerId)?.name ?? 'Unknown';
                return _BinCard(
                  order: order,
                  customerName: name,
                  daysLeft: notifier.daysLeftInBin(order),
                  onRestore: () {
                    notifier.restore(order.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Order restored')),
                    );
                  },
                  onDeleteForever: () =>
                      _confirmDeleteForever(context, notifier, order),
                );
              },
            ),
    );
  }

  void _confirmEmpty(BuildContext context, OrderNotifier notifier) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Empty Recycle Bin?'),
        content: const Text(
            'This permanently deletes every order in the bin. This cannot be '
            'undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              notifier.emptyRecycleBin();
              Navigator.of(ctx).pop();
            },
            child: const Text('Delete All'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteForever(
      BuildContext context, OrderNotifier notifier, Order order) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete forever?'),
        content: const Text(
            'This permanently deletes the order. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              notifier.deleteForever(order.id);
              Navigator.of(ctx).pop();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

/// A single Recycle Bin entry: order summary + days-left chip + actions.
class _BinCard extends StatelessWidget {
  final Order order;
  final String customerName;
  final int daysLeft;
  final VoidCallback onRestore;
  final VoidCallback onDeleteForever;

  const _BinCard({
    required this.order,
    required this.customerName,
    required this.daysLeft,
    required this.onRestore,
    required this.onDeleteForever,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(customerName,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      '${order.orderCode.isEmpty ? '' : '${order.orderCode} · '}'
                      '${Fmt.dayMonthYear.format(order.eventDate)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    if (order.eventTypes.isNotEmpty)
                      Text(order.eventTypes.join(', '),
                          style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: (daysLeft <= 3 ? AppColors.danger : AppColors.primary)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  daysLeft <= 0 ? 'Due today' : '$daysLeft d left',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: daysLeft <= 3 ? AppColors.danger : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: onDeleteForever,
                icon: const Icon(Icons.delete_forever, size: 18),
                label: const Text('Delete'),
                style:
                    TextButton.styleFrom(foregroundColor: AppColors.danger),
              ),
              const SizedBox(width: 4),
              ElevatedButton.icon(
                onPressed: onRestore,
                icon: const Icon(Icons.restore, size: 18),
                label: const Text('Restore'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
