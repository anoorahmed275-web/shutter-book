import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/customer.dart';
import '../../models/order.dart';
import '../../models/payment.dart';
import '../../providers/auth_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/payment_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../utils/contact_launcher.dart';
import '../../utils/format.dart';
import '../../utils/invoice.dart';
import '../../utils/invoice_service.dart';
import '../../utils/pipeline_status.dart';
import '../../widgets/common/app_amount_display.dart';
import '../../widgets/common/app_status_badge.dart';
import '../../widgets/common/service_tag.dart';
import '../../widgets/common/whatsapp_icon.dart';
import '../calendar/new_booking_form.dart';
import '../customers/customer_detail_screen.dart';
import '../payments/add_payment_sheet.dart';

/// WhatsApp brand green — used only for the share-to-WhatsApp action.
const _whatsappGreen = Color(0xFF25D366);

/// Order-centric detail page for a single booking. Mirrors the HTML
/// `renderOrderDetail`: a customer hero, an Event Details section and a
/// Payment Details section with Share / WhatsApp actions.
class OrderDetailScreen extends ConsumerWidget {
  final String orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  double _paidFor(Order order, List<Payment> payments) =>
      order.advanceAmount +
      payments
          .where((p) => p.orderId == order.id)
          .fold(0.0, (s, p) => s + p.amount);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    ref.watch(orderProvider);
    ref.watch(customerProvider);
    final payments = ref.watch(paymentProvider);

    final order = ref.read(orderProvider.notifier).byId(orderId);
    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Details')),
        body: const Center(child: Text('This booking no longer exists.')),
      );
    }
    final customer = ref.read(customerProvider.notifier).byId(order.customerId);
    final paid = _paidFor(order, payments);
    final balance = order.totalAmount - paid;
    final orderPayments = payments.where((p) => p.orderId == order.id).toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
        actions: [
          IconButton(
            tooltip: 'Edit booking',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () =>
                showNewBookingSheet(context, order.eventDate, order: order),
          ),
          IconButton(
            tooltip: 'Delete booking',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, ref, order),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // --- Customer hero (tap opens the customer's detail page) ---
          GestureDetector(
            onTap: customer == null
                ? null
                : () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            CustomerDetailScreen(customerId: customer.id),
                      ),
                    ),
            child: ClipRRect(
              borderRadius: AppRadius.xlAll,
              child: Stack(
                children: [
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
                                          style: const TextStyle(
                                              color: Colors.white70)),
                                    ],
                                  ),
                                ),
                              if (order.orderCode.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(order.orderCode,
                                      style: const TextStyle(
                                          color: Colors.white70, fontSize: 12)),
                                ),
                            ],
                          ),
                        ),
                        if ((customer?.phone ?? '').isNotEmpty) ...[
                          IconButton(
                            tooltip: 'Call',
                            icon: const Icon(Icons.call, color: Colors.white),
                            onPressed: () =>
                                launchCall(context, customer!.phone),
                          ),
                          Material(
                            color: _whatsappGreen,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              // Just opens the customer's chat, no message.
                              onTap: () =>
                                  launchWhatsApp(context, customer!.phone),
                              child: const Padding(
                                padding: EdgeInsets.all(8),
                                child: WhatsAppIcon(size: 20),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (balance <= 0) const _PaidRibbon(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // --- Event Details ---
          const _SectionHeader(icon: Icons.event, title: 'Event Details'),
          const SizedBox(height: 8),
          _Card(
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
                    AppStatusBadge(
                      label: order.effectiveStatus.label,
                      color: order.effectiveStatus.color,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final line in order.eventLines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                                child: Text(line.label,
                                    style: theme.textTheme.bodyMedium)),
                            Text(Fmt.dayMonthYear.format(line.date),
                                style: theme.textTheme.bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w700)),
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
                if (order.bookingDate != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        Expanded(
                            child: Text('Booked on',
                                style: theme.textTheme.bodySmall)),
                        Text(Fmt.dayMonthYear.format(order.bookingDate!),
                            style: theme.textTheme.bodySmall
                                ?.copyWith(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                if (order.venue != null && order.venue!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Icon(Icons.place_outlined,
                            size: 16,
                            color: theme.colorScheme.onSurfaceVariant),
                        const SizedBox(width: 6),
                        Expanded(
                            child: Text(order.venue!,
                                style: theme.textTheme.bodySmall)),
                      ],
                    ),
                  ),
                // Once In Progress (event day passed), allow marking Completed.
                if (order.effectiveStatus == PipelineStatus.ready) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Mark as Completed'),
                      onPressed: () => _confirmComplete(context, ref, order),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          // --- Notes (own tile, after Event Details) ---
          if (order.notes != null && order.notes!.trim().isNotEmpty) ...[
            const _SectionHeader(icon: Icons.notes, title: 'Notes'),
            const SizedBox(height: 8),
            _Card(
              child: Text(order.notes!, style: theme.textTheme.bodyMedium),
            ),
            const SizedBox(height: 18),
          ],

          // --- Payment Details ---
          const _SectionHeader(
              icon: Icons.currency_rupee, title: 'Payment Details'),
          const SizedBox(height: 8),
          _Card(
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
                    AppStatusBadge(
                      label: balance > 0
                          ? 'Balance ${Fmt.money(balance)}'
                          : 'Fully Paid',
                      color: balance > 0 ? AppColors.danger : AppColors.success,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (order.advanceAmount > 0)
                  _PaymentLine(
                    label: 'Advance',
                    date: order.bookingDate ?? order.eventDate,
                    amount: order.advanceAmount,
                  ),
                for (final p in orderPayments)
                  _PaymentLine(
                    label: 'Payment',
                    method: p.method,
                    date: p.date,
                    amount: p.amount,
                  ),
                if (order.advanceAmount <= 0 && orderPayments.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text('No payments recorded yet.',
                        style: theme.textTheme.bodySmall),
                  ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.tintOf(context),
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Column(
                    children: [
                      AppAmountRow(label: 'Total', amount: order.totalAmount),
                      AppAmountRow(label: 'Paid', amount: paid),
                      AppAmountRow(
                          label: 'Balance', amount: balance, isBalance: true),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Add Payment and Fully Paid share the same full-width size.
                SizedBox(
                  width: double.infinity,
                  child: balance > 0
                      ? ElevatedButton.icon(
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Add Payment'),
                          onPressed: () =>
                              showAddPaymentSheet(context, order, paid: paid),
                        )
                      : ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: AppColors.success,
                            disabledForegroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.check_circle, size: 18),
                          label: const Text('Fully Paid'),
                          onPressed: null,
                        ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.download_outlined, size: 18),
                        label: const Text('Download Invoice'),
                        onPressed: () => downloadAndOpenInvoice(
                          context,
                          order: order,
                          customer: customer,
                          payments: payments,
                          studio: ref.read(currentUserProvider),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Material(
                      color: _whatsappGreen,
                      borderRadius: AppRadius.mdAll,
                      child: InkWell(
                        borderRadius: AppRadius.mdAll,
                        onTap: () => sendInvoiceOnWhatsApp(
                          context,
                          order: order,
                          customer: customer,
                          payments: payments,
                          studio: ref.read(currentUserProvider),
                          message: _invoiceText(ref, order, customer, payments),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(12),
                          child: WhatsAppIcon(size: 22),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmComplete(BuildContext context, WidgetRef ref, Order order) {
    final paid = _paidFor(order, ref.read(paymentProvider));
    final due = order.totalAmount - paid;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark as completed?'),
        content: Text(due > 0
            ? 'This booking still has a balance of ${Fmt.money(due)}. '
                'Mark it as completed anyway?'
            : 'This booking will move to Completed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              ref
                  .read(orderProvider.notifier)
                  .updateStatus(order.id, PipelineStatus.delivered);
              Navigator.of(ctx).pop();
            },
            child: const Text('Mark Completed'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, Order order) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete booking?'),
        content: const Text(
            'This booking and its payment records will be moved to the Recycle Bin. You can restore them within 30 days.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              ref.read(orderProvider.notifier).delete(order.id);
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  String _invoiceText(WidgetRef ref, Order order, Customer? customer,
          List<Payment> payments) =>
      Invoice.forOrder(
        order: order,
        customer: customer,
        payments: payments,
        businessName: ref.read(currentUserProvider)?.displayBusinessName,
      );

  String _initials(String? name) {
    final n = (name ?? '').trim();
    if (n.isEmpty) return '?';
    final parts = n.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

/// Diagonal "PAID" ribbon shown in the corner of the customer hero when the
/// order is fully paid. Meant to sit inside a clipped [Stack].
class _PaidRibbon extends StatelessWidget {
  const _PaidRibbon();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 16,
      right: -34,
      child: Transform.rotate(
        angle: 0.7853981633974483, // 45°
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 4),
          color: AppColors.success,
          child: const Text(
            'PAID',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 11,
              letterSpacing: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  const _SectionHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(title,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: child,
    );
  }
}

class _PaymentLine extends StatelessWidget {
  final String label;
  final String? method;
  final DateTime date;
  final double amount;

  const _PaymentLine({
    required this.label,
    this.method,
    required this.date,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          const Icon(Icons.check_circle, size: 16, color: AppColors.success),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    method != null && method!.isNotEmpty
                        ? '$label · $method'
                        : label,
                    style: theme.textTheme.bodyMedium),
                Text(Fmt.dayMonthYear.format(date),
                    style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          Text(Fmt.money(amount),
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
