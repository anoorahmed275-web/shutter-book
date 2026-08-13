import 'package:appflowy_board/appflowy_board.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../models/order.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../theme/app_colors.dart';

// NOTE: appflowy_board's public API has shifted slightly across versions.
// This screen is written against the commonly-documented surface
// (AppFlowyBoardController / AppFlowyGroupData / AppFlowyGroupItem /
// AppFlowyBoardCardBuilder). If `flutter pub get` resolves a version with
// renamed members, adjust the few call sites below — the pipeline logic
// itself (Hive read/write) does not depend on the board package.

const List<PipelineStatus> _columns = PipelineStatusX.ordered;

String _stageLabel(PipelineStatus s) {
  switch (s) {
    case PipelineStatus.booked:
      return 'Booked';
    case PipelineStatus.shootDone:
      return 'Shoot Done';
    case PipelineStatus.editing:
      return 'Editing';
    case PipelineStatus.ready:
      return 'Ready';
    case PipelineStatus.delivered:
      return 'Delivered';
  }
}

class _OrderItem extends AppFlowyGroupItem {
  final Order order;
  _OrderItem(this.order);

  @override
  String get id => order.id;
}

class PipelineScreen extends ConsumerStatefulWidget {
  const PipelineScreen({super.key});

  @override
  ConsumerState<PipelineScreen> createState() => _PipelineScreenState();
}

class _PipelineScreenState extends ConsumerState<PipelineScreen> {
  late AppFlowyBoardController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AppFlowyBoardController(
      onMoveGroupItem: (groupId, fromIndex, toIndex) {
        // Reordering within a column — no status change needed, Hive order
        // of insertion doesn't matter for this prototype.
      },
      onMoveGroupItemToGroup: (fromGroupId, fromIndex, toGroupId, toIndex) {
        final newStatus = _columns.firstWhere(
          (s) => s.name == toGroupId,
          orElse: () => PipelineStatus.booked,
        );
        final group = _controller.getGroupController(fromGroupId);
        final item = group?.items[fromIndex];
        if (item is _OrderItem) {
          ref.read(orderProvider.notifier).updateStatus(item.order.id, newStatus);
        }
      },
    );
    _rebuildGroups();
  }

  void _rebuildGroups() {
    final orders = ref.read(orderProvider);
    for (final status in _columns) {
      final items = orders
          .where((o) => o.pipelineStatus == status)
          .map((o) => _OrderItem(o))
          .toList();
      _controller.addGroup(
        AppFlowyGroupData(
          id: status.name,
          name: _stageLabel(status),
          items: items,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Re-sync board groups whenever the underlying Hive data changes.
    ref.listen(orderProvider, (prev, next) {
      setState(() {
        _controller = AppFlowyBoardController(
          onMoveGroupItemToGroup: (fromGroupId, fromIndex, toGroupId, toIndex) {
            final newStatus = _columns.firstWhere(
              (s) => s.name == toGroupId,
              orElse: () => PipelineStatus.booked,
            );
            final group = _controller.getGroupController(fromGroupId);
            final item = group?.items[fromIndex];
            if (item is _OrderItem) {
              ref
                  .read(orderProvider.notifier)
                  .updateStatus(item.order.id, newStatus);
            }
          },
        );
        _rebuildGroups();
      });
    });

    return SafeArea(
      child: AppFlowyBoard(
        controller: _controller,
        groupConstraints: const BoxConstraints.tightFor(width: 260),
        cardBuilder: (context, group, item) {
          if (item is! _OrderItem) return const SizedBox.shrink();
          return AppFlowyGroupCard(
            key: ValueKey(item.id),
            child: _PipelineCard(order: item.order),
          );
        },
        headerBuilder: (context, group) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Text(group.headerData.groupName,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontSize: 15)),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('${group.items.length}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.gold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PipelineCard extends ConsumerWidget {
  final Order order;
  const _PipelineCard({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customer = ref.watch(customerProvider.notifier).byId(order.customerId);
    final dateStr = DateFormat('d MMM yyyy').format(order.eventDate);

    return GestureDetector(
      onTap: () => _showOrderPopup(context, ref, order, customer?.name ?? 'Unknown'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(customer?.name ?? 'Unknown customer',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontSize: 14)),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.event, size: 13, color: Colors.grey),
                const SizedBox(width: 4),
                Text(dateStr, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            if (order.venue != null && order.venue!.isNotEmpty) ...[
              const SizedBox(height: 3),
              Row(
                children: [
                  const Icon(Icons.place_outlined, size: 13, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(order.venue!,
                        style: Theme.of(context).textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: order.eventTypes
                  .map((t) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.forEventType(t).withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(t,
                            style: TextStyle(
                                fontSize: 11,
                                color: AppColors.forEventType(t))),
                      ))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  void _showOrderPopup(
      BuildContext context, WidgetRef ref, Order order, String customerName) {
    final next = order.pipelineStatus.next;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(customerName, style: Theme.of(ctx).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(DateFormat('EEEE, d MMM yyyy').format(order.eventDate)),
            if (order.venue != null && order.venue!.isNotEmpty)
              Text(order.venue!, style: Theme.of(ctx).textTheme.bodySmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: order.eventTypes
                  .map((t) => Chip(
                        label: Text(t, style: const TextStyle(fontSize: 12)),
                        backgroundColor:
                            AppColors.forEventType(t).withValues(alpha: 0.18),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 20),
            if (next != null)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    ref.read(orderProvider.notifier).updateStatus(order.id, next);
                    Navigator.of(ctx).pop();
                  },
                  child: Text('Move to ${_stageLabel(next)}'),
                ),
              )
            else
              const Text('This order has reached the final stage.'),
          ],
        ),
      ),
    );
  }
}
