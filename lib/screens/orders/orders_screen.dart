import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/order.dart';
import '../../providers/category_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/payment_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_search_bar.dart';
import '../../widgets/common/order_card.dart';

/// Filter state for the Orders list.
class _OrderFilters {
  String? category;
  PipelineStatus? status;
  String payment; // 'all' | 'paid' | 'pending'

  _OrderFilters({this.payment = 'all'});

  /// The filter-sheet filters (category/payment); the stage chips are shown
  /// separately and are not counted here.
  bool get isActive => category != null || payment != 'all';
}

/// The stage filter chips, in display order. With none selected every stage
/// is shown; tapping the selected chip again clears it.
const _stageOptions = <(PipelineStatus?, String)>[
  (PipelineStatus.booked, 'Booking'),
  (PipelineStatus.ready, 'In Progress'),
  (PipelineStatus.delivered, 'Completed'),
];

class OrdersScreen extends ConsumerStatefulWidget {
  /// When true (from Dashboard "Pending Payments"), pre-filters to orders with
  /// an outstanding balance and shows its own AppBar.
  final bool onlyWithBalance;

  const OrdersScreen({super.key, this.onlyWithBalance = false});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  String _query = '';
  late final _OrderFilters _filters =
      _OrderFilters(payment: widget.onlyWithBalance ? 'pending' : 'all');

  /// Bulk-selection state for deleting multiple orders at once.
  bool _selecting = false;
  final Set<String> _selectedIds = {};

  void _exitSelection() => setState(() {
        _selecting = false;
        _selectedIds.clear();
      });

  void _toggleSelected(String id) => setState(() {
        if (!_selectedIds.remove(id)) _selectedIds.add(id);
      });

  void _confirmDeleteSelected() {
    final count = _selectedIds.length;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete $count order${count == 1 ? '' : 's'}?'),
        content: const Text(
            'The selected bookings and their payment records will be moved to '
            'the Recycle Bin. You can restore them within 30 days.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              ref.read(orderProvider.notifier).deleteMany(_selectedIds);
              Navigator.of(ctx).pop();
              _exitSelection();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  double _paidFor(Order order, List payments) =>
      order.advanceAmount +
      payments
          .where((p) => p.orderId == order.id)
          .fold(0.0, (s, p) => s + p.amount);

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(orderProvider);
    final payments = ref.watch(paymentProvider);
    final customerNotifier = ref.watch(customerProvider.notifier);
    ref.watch(customerProvider);
    ref.watch(categoryProvider);

    // Filter + search.
    final q = _query.trim().toLowerCase();
    var visible = orders.where((o) {
      final customer = customerNotifier.byId(o.customerId);
      final paid = _paidFor(o, payments);
      final balance = o.totalAmount - paid;

      if (_filters.category != null &&
          !o.eventTypes.contains(_filters.category)) {
        return false;
      }
      if (_filters.status != null && o.effectiveStatus != _filters.status) {
        return false;
      }
      if (_filters.payment == 'pending' && balance <= 0) return false;
      if (_filters.payment == 'paid' && balance > 0) return false;

      if (q.isNotEmpty) {
        final haystack = [
          customer?.name ?? '',
          customer?.phone ?? '',
          o.venue ?? '',
          o.eventTypes.join(' '),
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.eventDate.compareTo(a.eventDate));

    final content = Column(
      children: [
        // The bulk-delete bar only appears while selecting, so it no longer
        // reserves space at the top when idle. The "Select" entry point lives
        // in the filter row below (and long-press on a card also starts it).
        if (_selecting)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_selectedIds.length} selected',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: _exitSelection,
                  child: const Text('Cancel'),
                ),
                IconButton(
                  tooltip: 'Delete selected',
                  icon:
                      const Icon(Icons.delete_outline, color: AppColors.danger),
                  onPressed:
                      _selectedIds.isEmpty ? null : _confirmDeleteSelected,
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Column(
            children: [
              AppSearchBar(
                onChanged: (v) => setState(() => _query = v),
                filterActive: _filters.isActive,
                onFilterTap: _openFilters,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 34,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _stageOptions.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, i) {
                          final (value, label) = _stageOptions[i];
                          final selected = _filters.status == value;
                          return ChoiceChip(
                            label: Text(label),
                            selected: selected,
                            // Highlight only — no checkmark (saves space).
                            showCheckmark: false,
                            onSelected: (_) => setState(() =>
                                _filters.status = selected ? null : value),
                          );
                        },
                      ),
                    ),
                  ),
                  // Multi-select delete is disabled for now — keep the entry
                  // point commented so it can be re-enabled later.
                  // if (!_selecting)
                  //   IconButton(
                  //     tooltip: 'Select orders',
                  //     visualDensity: VisualDensity.compact,
                  //     icon: const Icon(Icons.checklist, size: 20),
                  //     onPressed: () => setState(() => _selecting = true),
                  //   ),
                ],
              ),
            ],
          ),
        ),
        if (_filters.isActive)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextButton.icon(
                onPressed: () => setState(() => _filters
                  ..category = null
                  ..status = null
                  ..payment = 'all'),
                icon: const Icon(Icons.close, size: 16),
                label: const Text('Clear filters'),
              ),
            ),
          ),
        Expanded(
          child: visible.isEmpty
              ? AppEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title:
                      orders.isEmpty ? 'No orders yet' : 'No matching orders',
                  message: orders.isEmpty
                      ? 'Create your first booking using the + button.'
                      : 'Try adjusting your search or filters.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                  itemCount: visible.length,
                  itemBuilder: (context, i) {
                    final order = visible[i];
                    final paid = _paidFor(order, payments);
                    final isSelected = _selectedIds.contains(order.id);
                    final card = OrderCard(
                      order: order,
                      customerName:
                          customerNotifier.byId(order.customerId)?.name ??
                              'Unknown',
                      customerPhone:
                          customerNotifier.byId(order.customerId)?.phone ?? '',
                      paid: paid,
                    );
                    return GestureDetector(
                      // Multi-select delete disabled for now — long-press entry
                      // point kept commented so it can be re-enabled later.
                      // onLongPress: () => setState(() {
                      //   _selecting = true;
                      //   _selectedIds.add(order.id);
                      // }),
                      onTap:
                          _selecting ? () => _toggleSelected(order.id) : null,
                      child: Stack(
                        children: [
                          // In selection mode, block the card's own tap/navigation.
                          AbsorbPointer(absorbing: _selecting, child: card),
                          if (_selecting)
                            Positioned(
                              top: 12,
                              right: 12,
                              child: Icon(
                                isSelected
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          if (isSelected)
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 0,
                              bottom: 12,
                              child: IgnorePointer(
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                        color: AppColors.primary, width: 2),
                                    color: AppColors.primary
                                        .withValues(alpha: 0.06),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );

    if (!widget.onlyWithBalance) return SafeArea(child: content);
    return Scaffold(
      appBar: AppBar(title: const Text('Pending Payments')),
      body: content,
    );
  }

  void _openFilters() {
    final categories = ref.read(categoryNamesProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Filter Orders',
                  style: Theme.of(context).textTheme.headlineSmall),
              AppSpacing.gapLg,
              DropdownButtonFormField<String?>(
                initialValue: _filters.category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Event category'),
                items: [
                  const DropdownMenuItem(
                      value: null, child: Text('All categories')),
                  ...categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c))),
                ],
                onChanged: (v) => setSheet(() => _filters.category = v),
              ),
              AppSpacing.gapMd,
              DropdownButtonFormField<String>(
                initialValue: _filters.payment,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Payment status'),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All')),
                  DropdownMenuItem(
                      value: 'pending', child: Text('Pending balance')),
                  DropdownMenuItem(value: 'paid', child: Text('Fully paid')),
                ],
                onChanged: (v) => setSheet(() => _filters.payment = v ?? 'all'),
              ),
              AppSpacing.gapXl,
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {});
                    Navigator.of(context).pop();
                  },
                  child: const Text('Apply Filters'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
