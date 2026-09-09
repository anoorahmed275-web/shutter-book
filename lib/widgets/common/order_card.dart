import 'package:flutter/material.dart';
import '../../models/order.dart';
import '../../screens/orders/order_detail_screen.dart';
import '../../screens/payments/add_payment_sheet.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../utils/pipeline_status.dart';

/// Shared style so the "Add Payment" and disabled "Fully Paid" buttons render
/// at exactly the same size.
final ButtonStyle _payButtonStyle = ElevatedButton.styleFrom(
  backgroundColor: AppColors.success,
  foregroundColor: Colors.white,
  disabledBackgroundColor: AppColors.success,
  disabledForegroundColor: Colors.white,
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
  minimumSize: const Size(0, 0),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

/// The full order card used by the Orders list and the calendar's Recent
/// Orders section. Mirrors the HTML `orderCard`: customer + booked date on top,
/// event lines with service tags + Total/Pending below, and a status ribbon.
class OrderCard extends StatelessWidget {
  final Order order;
  final String customerName;
  final String customerPhone;
  final double paid;

  /// Optional coloured stripe drawn down the left edge (used by the calendar's
  /// selected-day list to cycle an accent per slot). When null, no stripe.
  final Color? accentStripe;

  const OrderCard({
    super.key,
    required this.order,
    required this.customerName,
    required this.customerPhone,
    required this.paid,
    this.accentStripe,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final balance = order.totalAmount - paid;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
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
                            if (customerPhone.isNotEmpty)
                              Text(customerPhone,
                                  style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (order.orderCode.isNotEmpty)
                            Text(order.orderCode,
                                style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700)),
                          if (order.bookingDate != null)
                            Text(
                                'Booked ${Fmt.dayMonthYear.format(order.bookingDate!)}',
                                style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 22),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ConstrainedBox(
                          // Reserve room for up to 4 event lines so every order
                          // tile is the same height whether it has 1, 2 or 4
                          // event dates.
                          constraints: const BoxConstraints(minHeight: 108),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Show up to 4 event days; more collapse to "...".
                              for (final line in order.eventLines.take(4))
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      Text(Fmt.dayMonthYear.format(line.date),
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                  fontWeight: FontWeight.w600)),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(line.label,
                                            style: theme.textTheme.bodyMedium,
                                            overflow: TextOverflow.ellipsis),
                                      ),
                                    ],
                                  ),
                                ),
                              if (order.eventLines.length > 4)
                                Text('...', style: theme.textTheme.bodyMedium),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _amountLine(theme, 'Total', order.totalAmount,
                              AppColors.primary),
                          const SizedBox(height: 2),
                          _amountLine(
                              theme,
                              'Pending',
                              balance,
                              balance > 0
                                  ? AppColors.danger
                                  : AppColors.success),
                          const SizedBox(height: 10),
                          // Add Payment and Fully Paid share the same size.
                          SizedBox(
                            width: 150,
                            child: balance > 0
                                ? ElevatedButton.icon(
                                    style: _payButtonStyle,
                                    icon: const Icon(Icons.add, size: 16),
                                    label: const Text('Add Payment',
                                        maxLines: 1, softWrap: false),
                                    onPressed: () => showAddPaymentSheet(
                                        context, order,
                                        paid: paid),
                                  )
                                : ElevatedButton.icon(
                                    style: _payButtonStyle,
                                    icon: const Icon(Icons.check, size: 16),
                                    label: const Text('Fully Paid',
                                        maxLines: 1, softWrap: false),
                                    onPressed: null,
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              color: order.effectiveStatus.color,
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    order.effectiveStatus.label,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => OrderDetailScreen(orderId: order.id),
          ),
        ),
        child: accentStripe == null
            ? content
            : IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 5, color: accentStripe),
                    Expanded(child: content),
                  ],
                ),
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
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w700, color: valueColor)),
        ],
      );
}
