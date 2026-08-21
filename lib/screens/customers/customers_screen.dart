import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/customer.dart';
import '../../models/order.dart';
import '../../providers/category_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/payment_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common/app_amount_display.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_search_bar.dart';
import '../../widgets/common/app_status_badge.dart';
import '../payments/add_payment_sheet.dart';

class CustomersScreen extends ConsumerStatefulWidget {
  /// When true (legacy tap-through), only customers with an outstanding
  /// balance are shown and the screen shows its own AppBar.
  final bool onlyWithBalance;

  const CustomersScreen({super.key, this.onlyWithBalance = false});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  String _query = '';
  String? _expandedId;

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(customerProvider);
    final orders = ref.watch(orderProvider);
    final payments = ref.watch(paymentProvider);
    ref.watch(categoryProvider);

    double paidFor(Order o) =>
        o.advanceAmount +
        payments
            .where((p) => p.orderId == o.id)
            .fold(0.0, (s, p) => s + p.amount);

    final q = _query.trim().toLowerCase();
    var visible = customers.where((c) {
      if (q.isNotEmpty &&
          !c.name.toLowerCase().contains(q) &&
          !c.phone.toLowerCase().contains(q)) {
        return false;
      }
      if (widget.onlyWithBalance) {
        final custOrders = orders.where((o) => o.customerId == c.id);
        final bal = custOrders.fold(
            0.0, (s, o) => s + (o.totalAmount - paidFor(o)));
        if (bal <= 0) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.onlyWithBalance) ...[
                Text('Customers',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
              ],
              AppSearchBar(onChanged: (v) => setState(() => _query = v)),
            ],
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? AppEmptyState(
                  icon: Icons.people_outline,
                  title: customers.isEmpty
                      ? 'No customers yet'
                      : 'No matching customers',
                  message: customers.isEmpty
                      ? 'Customers are added when you create a booking with +.'
                      : 'Try a different search.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                  itemCount: visible.length,
                  itemBuilder: (context, i) {
                    final customer = visible[i];
                    final custOrders = orders
                        .where((o) => o.customerId == customer.id)
                        .toList()
                      ..sort((a, b) => b.eventDate.compareTo(a.eventDate));
                    return _CustomerCard(
                      customer: customer,
                      orders: custOrders,
                      paidFor: paidFor,
                      expanded: _expandedId == customer.id,
                      onToggle: () => setState(() => _expandedId =
                          _expandedId == customer.id ? null : customer.id),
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
}

class _CustomerCard extends ConsumerWidget {
  final Customer customer;
  final List<Order> orders;
  final double Function(Order) paidFor;
  final bool expanded;
  final VoidCallback onToggle;

  const _CustomerCard({
    required this.customer,
    required this.orders,
    required this.paidFor,
    required this.expanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final categoryNotifier = ref.watch(categoryProvider.notifier);
    final totalAmount = orders.fold(0.0, (s, o) => s + o.totalAmount);
    final totalPaid = orders.fold(0.0, (s, o) => s + paidFor(o));
    final totalBalance = totalAmount - totalPaid;
    final categories =
        orders.expand((o) => o.eventTypes).toSet().toList();
    final outstandingOrders =
        orders.where((o) => o.totalAmount - paidFor(o) > 0).toList();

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
          InkWell(
            onTap: orders.isEmpty ? null : onToggle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(customer.name,
                              style: theme.textTheme.titleMedium),
                          Text(customer.phone,
                              style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                    if (orders.isNotEmpty)
                      Icon(expanded ? Icons.expand_less : Icons.expand_more,
                          color: theme.colorScheme.onSurfaceVariant),
                  ],
                ),
                if (categories.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: categories
                        .map((t) => AppStatusBadge(
                            label: t, color: categoryNotifier.colorFor(t)))
                        .toList(),
                  ),
                ],
                if (orders.isNotEmpty) ...[
                  const Divider(height: 22),
                  AppAmountRow(label: 'Amount', amount: totalAmount),
                  AppAmountRow(
                      label: 'Balance',
                      amount: totalBalance,
                      isBalance: true),
                ] else
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('No orders yet',
                        style: theme.textTheme.bodySmall),
                  ),
              ],
            ),
          ),

          // Fully-paid / Add Payment CTA row.
          if (orders.isNotEmpty) ...[
            const SizedBox(height: 10),
            if (totalBalance <= 0)
              const AppStatusBadge(
                  label: 'Fully Paid', color: AppColors.success)
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Payment'),
                  onPressed: () => _onAddPayment(context, outstandingOrders),
                ),
              ),
          ],

          // Expanded per-order detail.
          if (expanded)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                children: [
                  for (final o in orders)
                    _OrderRow(
                        order: o,
                        paid: paidFor(o),
                        colorFor: categoryNotifier.colorFor),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _onAddPayment(BuildContext context, List<Order> outstanding) {
    if (outstanding.length == 1) {
      showAddPaymentSheet(context, outstanding.first, paid: paidFor(outstanding.first));
      return;
    }
    // Multiple outstanding orders — let the user choose which one.
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Which order?', style: TextStyle(fontSize: 16)),
            ),
            for (final o in outstanding)
              ListTile(
                title: Text(o.eventTypes.isNotEmpty
                    ? o.eventTypes.join(', ')
                    : 'Booking'),
                subtitle: Text(Fmt.dayMonthYear.format(o.eventDate)),
                trailing: Text(
                    Fmt.money(o.totalAmount - paidFor(o)),
                    style: const TextStyle(color: AppColors.danger)),
                onTap: () {
                  Navigator.of(context).pop();
                  showAddPaymentSheet(context, o, paid: paidFor(o));
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  final Order order;
  final double paid;
  final Color Function(String) colorFor;

  const _OrderRow(
      {required this.order, required this.paid, required this.colorFor});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final balance = order.totalAmount - paid;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  children: order.eventTypes
                      .map((t) => Text('#$t',
                          style:
                              TextStyle(fontSize: 12, color: colorFor(t))))
                      .toList(),
                ),
              ),
              Text(Fmt.dayMonthYear.format(order.eventDate),
                  style: theme.textTheme.bodySmall),
            ],
          ),
          if (order.venue != null && order.venue!.isNotEmpty)
            Text(order.venue!, style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          AppAmountRow(label: 'Total', amount: order.totalAmount),
          AppAmountRow(label: 'Paid', amount: paid),
          AppAmountRow(label: 'Balance', amount: balance, isBalance: true),
          if (balance > 0) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.add, size: 16),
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
}
