import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../models/customer.dart';
import '../../models/order.dart';
import '../../models/payment.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/payment_provider.dart';
import '../../theme/app_colors.dart';

final _currency =
    NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

class CustomersScreen extends ConsumerStatefulWidget {
  /// When true (used by the Home "Pending Payments" tap-through), only
  /// customers with at least one order carrying a balance are shown.
  final bool onlyWithBalance;

  const CustomersScreen({super.key, this.onlyWithBalance = false});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  String? _expandedCustomerId;

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(customerProvider);
    final orders = ref.watch(orderProvider);

    List<Customer> visible = customers;
    if (widget.onlyWithBalance) {
      final idsWithBalance =
          orders.where((o) => o.balance > 0).map((o) => o.customerId).toSet();
      visible = customers.where((c) => idsWithBalance.contains(c.id)).toList();
    }

    final body = ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: visible.length,
      itemBuilder: (context, index) {
        final customer = visible[index];
        final customerOrders =
            orders.where((o) => o.customerId == customer.id).toList();
        final totalBalance =
            customerOrders.fold(0.0, (sum, o) => sum + o.balance);
        final expanded = _expandedCustomerId == customer.id;

        return Card(
          child: Column(
            children: [
              ListTile(
                title: Text(customer.name,
                    style: Theme.of(context).textTheme.titleMedium),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(customer.phone),
                    if (customerOrders.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: customerOrders
                            .expand((o) => o.eventTypes)
                            .toSet()
                            .map((t) => Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.forEventType(t)
                                        .withValues(alpha: 0.18),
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
                  ],
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      totalBalance > 0
                          ? _currency.format(totalBalance)
                          : 'Fully Paid',
                      style: TextStyle(
                        color: totalBalance > 0
                            ? AppColors.danger
                            : AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Icon(expanded ? Icons.expand_less : Icons.expand_more,
                        color: Colors.grey),
                  ],
                ),
                onTap: () => setState(() {
                  _expandedCustomerId = expanded ? null : customer.id;
                }),
              ),
              if (expanded)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: _CustomerExpansion(
                      customer: customer, orders: customerOrders),
                ),
            ],
          ),
        );
      },
    );

    if (!widget.onlyWithBalance) return body;

    return Scaffold(
      appBar: AppBar(title: const Text('Pending Payments')),
      body: body,
    );
  }
}

class _CustomerExpansion extends ConsumerWidget {
  final Customer customer;
  final List<Order> orders;

  const _CustomerExpansion({required this.customer, required this.orders});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        if (customer.notes != null && customer.notes!.isNotEmpty) ...[
          Text('Notes', style: Theme.of(context).textTheme.labelLarge),
          Text(customer.notes!),
          const SizedBox(height: 12),
        ],
        for (final order in orders) _OrderBlock(order: order),
        if (orders.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No orders yet for this customer.'),
          ),
      ],
    );
  }
}

class _OrderBlock extends ConsumerWidget {
  final Order order;
  const _OrderBlock({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payments = ref.watch(paymentProvider.notifier).forOrder(order.id);
    final paidSoFar = order.advanceAmount +
        payments.fold(0.0, (sum, p) => sum + p.amount);
    final balance = order.totalAmount - paidSoFar;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  children: order.eventTypes
                      .map((t) => Text('#$t',
                          style: TextStyle(
                              fontSize: 12,
                              color: AppColors.forEventType(t))))
                      .toList(),
                ),
              ),
              Text(DateFormat('d MMM yyyy').format(order.eventDate),
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          if (order.venue != null && order.venue!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(order.venue!, style: Theme.of(context).textTheme.bodySmall),
            ),
          const SizedBox(height: 8),
          _row('Total', _currency.format(order.totalAmount)),
          _row('Advance', _currency.format(order.advanceAmount)),
          _row(
            'Balance',
            _currency.format(balance),
            color: balance > 0 ? AppColors.danger : AppColors.success,
          ),
          if (payments.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Payment history', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 4),
            ...payments.map((p) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Icon(
                          p.type == PaymentType.advance
                              ? Icons.arrow_downward
                              : Icons.check_circle_outline,
                          size: 14,
                          color: AppColors.success),
                      const SizedBox(width: 6),
                      Text(DateFormat('d MMM').format(p.date),
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(width: 8),
                      Text(_currency.format(p.amount)),
                    ],
                  ),
                )),
          ],
          const SizedBox(height: 10),
          if (balance > 0)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Payment'),
                onPressed: () => _showAddPaymentDialog(context, ref, order, balance),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label),
            Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      );

  void _showAddPaymentDialog(
      BuildContext context, WidgetRef ref, Order order, double balance) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Payment'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
              labelText: 'Amount', hintText: 'Up to ${_currency.format(balance)}'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final amount = double.tryParse(controller.text.trim());
              if (amount == null || amount <= 0) return;
              ref.read(paymentProvider.notifier).add(
                    orderId: order.id,
                    amount: amount,
                    type: PaymentType.balance,
                  );
              Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
