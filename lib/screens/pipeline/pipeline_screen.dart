import 'package:appflowy_board/appflowy_board.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../controllers/customer_controllers.dart';
import '../../controllers/database_providers.dart';
import '../../controllers/order_controllers.dart';
import '../../domain/models/order.dart';
import '../../theme/app_colors.dart';
import '../../widgets/async_value_view.dart';

// NOTE: appflowy_board's public API has shifted slightly across versions.
// This screen is written against the commonly-documented surface
// (AppFlowyBoardController / AppFlowyGroupData / AppFlowyGroupItem /
// AppFlowyBoardCardBuilder). If `flutter pub get` resolves a version with
// renamed members, adjust the few call sites below — the pipeline logic
// itself (SQLite read/write) does not depend on the board package.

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
  // Board data arrives asynchronously now, so the controller can no longer
  // be built synchronously in initState — it's created lazily, the first
  // time `orders` data actually arrives, and rebuilt from scratch on every
  // subsequent change exactly the way the old code did (see
  // `_resyncController` — same "throw away and rebuild" pattern as the
  // pre-2B `ref.listen(orderProvider, ...)` block, just gated by
  // AsyncValue instead of always-available synchronous data).
  AppFlowyBoardController? _controller;

  AppFlowyBoardController _buildController() {
    late final AppFlowyBoardController controller;
    controller = AppFlowyBoardController(
      onMoveGroupItem: (groupId, fromIndex, toIndex) {
        // Reordering within a column — no status change needed, insertion
        // order doesn't matter for this prototype.
      },
      onMoveGroupItemToGroup: (fromGroupId, fromIndex, toGroupId, toIndex) {
        final newStatus = _columns.firstWhere(
          (s) => s.name == toGroupId,
          orElse: () => PipelineStatus.booked,
        );
        final group = controller.getGroupController(fromGroupId);
        final item = group?.items[fromIndex];
        if (item is _OrderItem) {
          ref.read(orderRepositoryProvider).updateStatus(item.order.id, newStatus);
        }
      },
    );
    return controller;
  }

  void _rebuildGroups(AppFlowyBoardController controller, List<Order> orders) {
    for (final status in _columns) {
      final items = orders
          .where((o) => o.pipelineStatus == status)
          .map((o) => _OrderItem(o))
          .toList();
      controller.addGroup(
        AppFlowyGroupData(
          id: status.name,
          name: _stageLabel(status),
          items: items,
        ),
      );
    }
  }

  void _resyncController(List<Order> orders) {
    setState(() {
      final controller = _buildController();
      _rebuildGroups(controller, orders);
      _controller = controller;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(ordersProvider);

    // Re-sync board groups whenever the underlying data changes.
    ref.listen(ordersProvider, (prev, next) {
      next.whenData(_resyncController);
    });

    return SafeArea(
      child: AsyncValueView<List<Order>>(
        value: ordersAsync,
        onRetry: () => ref.invalidate(ordersProvider),
        data: (context, orders) {
          _controller ??= () {
            final controller = _buildController();
            _rebuildGroups(controller, orders);
            return controller;
          }();

          return AppFlowyBoard(
            controller: _controller!,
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
          );
        },
      ),
    );
  }
}

class _PipelineCard extends ConsumerWidget {
  final Order order;
  const _PipelineCard({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Replaces the invalid build()-time synchronous
    // `ref.watch(customerProvider.notifier).byId(...)` call. Falls back to
    // "Unknown customer" both for a genuinely missing customer AND for the
    // brief instant before this stream's first emission — by the time
    // this card exists, `customersByIdProvider` has almost always already
    // loaded (Pipeline's own board is itself gated on `ordersProvider`
    // having data first).
    final customersById = ref.watch(customersByIdProvider).valueOrNull ?? const {};
    final customer = customersById[order.customerId];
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
                    ref.read(orderRepositoryProvider).updateStatus(order.id, next);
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
