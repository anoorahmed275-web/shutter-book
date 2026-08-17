import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../controllers/customer_controllers.dart';
import '../../controllers/database_providers.dart';
import '../../controllers/order_controllers.dart';
import '../../controllers/payment_controllers.dart';
import '../../domain/models/customer.dart';
import '../../domain/models/money.dart';
import '../../domain/models/order.dart';
import '../../domain/models/payment.dart';
import '../../domain/order_financials.dart';
import '../../theme/app_colors.dart';
import '../../widgets/async_value_view.dart';

typedef _ScreenData = ({List<Customer> customers, List<Order> orders, List<Payment> payments});

/// Combines the three streams this screen needs into one [AsyncValue] so it
/// can render through the single shared [AsyncValueView]. `payments` here
/// is every payment app-wide (not per-order) — needed because the
/// collapsed-row balance badge and the `onlyWithBalance` filter must now
/// reconcile against every payment via [OrderFinancials] (F2), not the old
/// `Order.balance` shortcut.
AsyncValue<_ScreenData> _combine(
  AsyncValue<List<Customer>> customersAsync,
  AsyncValue<List<Order>> ordersAsync,
  AsyncValue<List<Payment>> paymentsAsync,
) {
  if (customersAsync.hasError) {
    return AsyncValue.error(customersAsync.error!, customersAsync.stackTrace!);
  }
  if (ordersAsync.hasError) {
    return AsyncValue.error(ordersAsync.error!, ordersAsync.stackTrace!);
  }
  if (paymentsAsync.hasError) {
    return AsyncValue.error(paymentsAsync.error!, paymentsAsync.stackTrace!);
  }
  final customers = customersAsync.valueOrNull;
  final orders = ordersAsync.valueOrNull;
  final payments = paymentsAsync.valueOrNull;
  if (customers == null || orders == null || payments == null) {
    return const AsyncValue.loading();
  }
  return AsyncValue.data((customers: customers, orders: orders, payments: payments));
}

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
    final combined = _combine(
      ref.watch(customersProvider),
      ref.watch(ordersProvider),
      ref.watch(allPaymentsProvider),
    );

    final body = AsyncValueView<_ScreenData>(
      value: combined,
      onRetry: () {
        ref.invalidate(customersProvider);
        ref.invalidate(ordersProvider);
        ref.invalidate(allPaymentsProvider);
      },
      data: (context, screenData) {
        final paymentsByOrder = <String, List<Payment>>{};
        for (final p in screenData.payments) {
          paymentsByOrder.putIfAbsent(p.orderId, () => []).add(p);
        }

        List<Customer> visible = screenData.customers;
        if (widget.onlyWithBalance) {
          final idsWithBalance = screenData.orders
              .where((o) => OrderFinancials.of(o, paymentsByOrder[o.id] ?? const [])
                  .hasOutstandingBalance)
              .map((o) => o.customerId)
              .toSet();
          visible = screenData.customers.where((c) => idsWithBalance.contains(c.id)).toList();
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: visible.length,
          itemBuilder: (context, index) {
            final customer = visible[index];
            final customerOrders =
                screenData.orders.where((o) => o.customerId == customer.id).toList();
            final totalBalance = customerOrders.fold(
              const Money.zero(),
              (sum, o) =>
                  sum + OrderFinancials.of(o, paymentsByOrder[o.id] ?? const []).balance,
            );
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
                          totalBalance.isPositive ? totalBalance.format() : 'Fully Paid',
                          style: TextStyle(
                            color: totalBalance.isPositive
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
                      child:
                          _CustomerExpansion(customer: customer, orders: customerOrders),
                    ),
                ],
              ),
            );
          },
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
    // Replaces the invalid build()-time synchronous
    // `ref.watch(paymentProvider.notifier).forOrder(order.id)` call — this
    // repository method is a real Stream now.
    final paymentsAsync = ref.watch(paymentsForOrderProvider(order.id));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08)),
      ),
      child: AsyncValueView<List<Payment>>(
        value: paymentsAsync,
        onRetry: () => ref.invalidate(paymentsForOrderProvider(order.id)),
        data: (context, payments) {
          final financials = OrderFinancials.of(order, payments);
          final balance = financials.balance;
          // Intentional behaviour change #3: reads the PaymentType.advance
          // row rather than an Order field — the domain Order has no
          // advanceAmount at all.
          final advancePaid = payments
              .where((p) => p.type == PaymentType.advance)
              .fold(const Money.zero(), (sum, p) => sum + p.amount);

          return Column(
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
                                  fontSize: 12, color: AppColors.forEventType(t))))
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
                  child:
                      Text(order.venue!, style: Theme.of(context).textTheme.bodySmall),
                ),
              const SizedBox(height: 8),
              _row('Total', order.totalAmount.format()),
              _row('Advance', advancePaid.format()),
              _row(
                'Balance',
                balance.format(),
                color: balance.isPositive ? AppColors.danger : AppColors.success,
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
                          Text(p.amount.format()),
                        ],
                      ),
                    )),
              ],
              const SizedBox(height: 10),
              if (balance.isPositive)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Payment'),
                    onPressed: () => _showAddPaymentDialog(context, ref, order, balance),
                  ),
                ),
            ],
          );
        },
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
      BuildContext context, WidgetRef ref, Order order, Money balance) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Payment'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
              labelText: 'Amount', hintText: 'Up to ${balance.format()}'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final rupees = double.tryParse(controller.text.trim());
              if (rupees == null || rupees <= 0) return;
              ref.read(paymentRepositoryProvider).add(
                    orderId: order.id,
                    amount: Money((rupees * 100).round()),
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
