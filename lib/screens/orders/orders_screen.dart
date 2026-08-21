import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/order.dart';
import '../../providers/category_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/payment_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/format.dart';
import '../../utils/pipeline_status.dart';
import '../../widgets/common/app_amount_display.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_search_bar.dart';
import '../../widgets/common/app_status_badge.dart';
import '../payments/add_payment_sheet.dart';
import '../pipeline/pipeline_screen.dart';

/// Filter state for the Orders list.
class _OrderFilters {
  String? category;
  PipelineStatus? status;
  String payment; // 'all' | 'paid' | 'pending'

  _OrderFilters({this.payment = 'all'});

  bool get isActive => category != null || status != null || payment != 'all';
}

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
      if (_filters.status != null && o.pipelineStatus != _filters.status) {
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
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Orders',
                        style: Theme.of(context).textTheme.headlineMedium),
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PipelineScreen()),
                    ),
                    icon: const Icon(Icons.view_kanban_outlined, size: 18),
                    label: const Text('Pipeline'),
                  ),
                ],
              ),
              AppSearchBar(
                onChanged: (v) => setState(() => _query = v),
                filterActive: _filters.isActive,
                onFilterTap: _openFilters,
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
                  title: orders.isEmpty ? 'No orders yet' : 'No matching orders',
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
                    return _OrderCard(
                      order: order,
                      customerName:
                          customerNotifier.byId(order.customerId)?.name ??
                              'Unknown',
                      customerPhone:
                          customerNotifier.byId(order.customerId)?.phone ?? '',
                      paid: paid,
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
                  const DropdownMenuItem(value: null, child: Text('All categories')),
                  ...categories.map(
                      (c) => DropdownMenuItem(value: c, child: Text(c))),
                ],
                onChanged: (v) => setSheet(() => _filters.category = v),
              ),
              AppSpacing.gapMd,
              DropdownButtonFormField<PipelineStatus?>(
                initialValue: _filters.status,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Pipeline status'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All stages')),
                  ...PipelineStatusX.ordered.map((s) =>
                      DropdownMenuItem(value: s, child: Text(s.label))),
                ],
                onChanged: (v) => setSheet(() => _filters.status = v),
              ),
              AppSpacing.gapMd,
              DropdownButtonFormField<String>(
                initialValue: _filters.payment,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Payment status'),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All')),
                  DropdownMenuItem(value: 'pending', child: Text('Pending balance')),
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

class _OrderCard extends ConsumerWidget {
  final Order order;
  final String customerName;
  final String customerPhone;
  final double paid;

  const _OrderCard({
    required this.order,
    required this.customerName,
    required this.customerPhone,
    required this.paid,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final categoryNotifier = ref.watch(categoryProvider.notifier);
    final balance = order.totalAmount - paid;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outline),
        boxShadow: theme.brightness == Brightness.light
            ? [
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.05),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(customerName, style: theme.textTheme.titleMedium),
                    if (customerPhone.isNotEmpty)
                      Text(customerPhone, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              AppStatusBadge(
                label: order.pipelineStatus.label,
                color: order.pipelineStatus.color,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: order.eventTypes
                .map((t) => AppStatusBadge(
                    label: t, color: categoryNotifier.colorFor(t)))
                .toList(),
          ),
          const SizedBox(height: 10),
          _iconRow(theme, Icons.event_outlined,
              Fmt.dayMonthYear.format(order.eventDate)),
          if (order.venue != null && order.venue!.isNotEmpty)
            _iconRow(theme, Icons.place_outlined, order.venue!),
          const Divider(height: 20),
          AppAmountRow(label: 'Total', amount: order.totalAmount),
          AppAmountRow(label: 'Paid', amount: paid),
          AppAmountRow(label: 'Balance', amount: balance, isBalance: true),
          if (balance > 0) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Payment'),
                onPressed: () =>
                    showAddPaymentSheet(context, order, paid: paid),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _iconRow(ThemeData theme, IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Row(
          children: [
            Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Expanded(
              child: Text(text,
                  style: theme.textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      );
}
