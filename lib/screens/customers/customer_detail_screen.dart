import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/order.dart';
import '../../models/payment.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/payment_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../utils/format.dart';
import '../../utils/pipeline_status.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_status_badge.dart';
import '../../widgets/common/service_tag.dart';
import '../orders/order_detail_screen.dart';
import '../payments/add_payment_sheet.dart';

/// A customer's own page: a hero with their details + every one of their
/// orders as a bare order card. Mirrors the HTML `renderCustomerDetail`.
class CustomerDetailScreen extends ConsumerWidget {
  final String customerId;

  const CustomerDetailScreen({super.key, required this.customerId});

  double _paidFor(Order order, List<Payment> payments) =>
      order.advanceAmount +
      payments
          .where((p) => p.orderId == order.id)
          .fold(0.0, (s, p) => s + p.amount);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(customerProvider);
    final payments = ref.watch(paymentProvider);
    final customer = ref.read(customerProvider.notifier).byId(customerId);

    final orders = ref
        .watch(orderProvider)
        .where((o) => o.customerId == customerId)
        .toList()
      ..sort((a, b) => b.eventDate.compareTo(a.eventDate));

    return Scaffold(
      appBar: AppBar(title: Text(customer?.name ?? 'Customer')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // --- Hero ---
          Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryDark],
              ),
              borderRadius: AppRadius.xlAll,
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: Text(_initials(customer?.name),
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 20)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(customer?.name ?? 'Unknown customer',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w700)),
                      if ((customer?.phone ?? '').isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Row(
                            children: [
                              const Icon(Icons.phone,
                                  size: 14, color: Colors.white70),
                              const SizedBox(width: 6),
                              Text(customer!.phone,
                                  style:
                                      const TextStyle(color: Colors.white70)),
                            ],
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                            '${orders.length} order${orders.length == 1 ? '' : 's'}',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12)),
                      ),
                    ],
                  ),
                ),
                if (customer != null)
                  IconButton(
                    tooltip: 'Edit customer',
                    icon: const Icon(Icons.edit_outlined, color: Colors.white),
                    onPressed: () => _editCustomer(context, ref, customer),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (orders.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 32),
              child: AppEmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No orders yet',
                message: 'This customer has no bookings yet.',
              ),
            )
          else
            for (final o in orders)
              _BareOrderCard(
                order: o,
                paid: _paidFor(o, payments),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => OrderDetailScreen(orderId: o.id),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  void _editCustomer(BuildContext context, WidgetRef ref, customer) {
    final name = TextEditingController(text: customer.name);
    final phone = TextEditingController(text: customer.phone);
    String? error;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) => AlertDialog(
          title: const Text('Edit Customer'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration:
                    InputDecoration(labelText: 'Name', errorText: error),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Number'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (name.text.trim().isEmpty) {
                  setDialog(() => error = 'Name is required');
                  return;
                }
                customer
                  ..name = name.text.trim()
                  ..phone = phone.text.trim();
                ref.read(customerProvider.notifier).update(customer);
                Navigator.of(dialogContext).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Customer updated')),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  String _initials(String? name) {
    final n = (name ?? '').trim();
    return n.isEmpty ? '?' : n[0].toUpperCase();
  }
}

/// An order card without customer info — for the customer's own detail page.
/// Mirrors the HTML `orderCardBare`.
class _BareOrderCard extends StatelessWidget {
  final Order order;
  final double paid;
  final VoidCallback onTap;

  const _BareOrderCard(
      {required this.order, required this.paid, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final balance = order.totalAmount - paid;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (order.orderCode.isNotEmpty)
                        Text(order.orderCode,
                            style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700)),
                      const Spacer(),
                      if (order.bookingDate != null)
                        Text('Booked ${Fmt.dayMonthYear.format(order.bookingDate!)}',
                            style: theme.textTheme.bodySmall),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final line in order.eventLines)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                            Fmt.dayMonthYear.format(line.date),
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                    fontWeight:
                                                        FontWeight.w600)),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(line.label,
                                              style: theme.textTheme.bodyMedium,
                                              overflow: TextOverflow.ellipsis),
                                        ),
                                      ],
                                    ),
                                    if (line.services.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Wrap(
                                          spacing: 4,
                                          runSpacing: 4,
                                          children: line.services
                                              .map((s) => ServiceTag(s))
                                              .toList(),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _amountLine(theme, 'Total', order.totalAmount,
                              AppColors.primary),
                          const SizedBox(height: 2),
                          _amountLine(theme, 'Pending', balance,
                              balance > 0
                                  ? AppColors.danger
                                  : AppColors.success),
                          const SizedBox(height: 10),
                          if (balance > 0)
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                minimumSize: const Size(0, 0),
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('Add Payment'),
                              onPressed: () => showAddPaymentSheet(
                                  context, order,
                                  paid: paid),
                            )
                          else
                            const AppStatusBadge(
                                label: 'Fully Paid', color: AppColors.success),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              color: order.pipelineStatus.color,
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (order.pipelineStatus == PipelineStatus.delivered) ...[
                    const Icon(Icons.check, size: 14, color: Colors.white),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    order.pipelineStatus == PipelineStatus.delivered
                        ? 'Completed'
                        : order.pipelineStatus.label,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _amountLine(
          ThemeData theme, String label, double amount, Color valueColor) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label  ',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          Text(Fmt.money(amount),
              style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700, color: valueColor)),
        ],
      );
}
