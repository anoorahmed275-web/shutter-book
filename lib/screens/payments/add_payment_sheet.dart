import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/order.dart';
import '../../models/payment.dart';
import '../../providers/payment_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/format.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_amount_display.dart';

/// Opens the reusable Add Payment form. [balance] is the current outstanding
/// amount; the form prevents overpayment.
Future<void> showAddPaymentSheet(
  BuildContext context,
  Order order, {
  required double paid,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    // Use the sheet's own context so the keyboard inset is tracked live and the
    // sheet lifts above the keyboard as it opens/closes.
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
      child: _AddPaymentForm(order: order, paid: paid),
    ),
  );
}

class _AddPaymentForm extends ConsumerStatefulWidget {
  final Order order;
  final double paid;
  const _AddPaymentForm({required this.order, required this.paid});

  @override
  ConsumerState<_AddPaymentForm> createState() => _AddPaymentFormState();
}

class _AddPaymentFormState extends ConsumerState<_AddPaymentForm> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();
  String _method = 'Cash';
  String? _error;

  double get _balance => widget.order.totalAmount - widget.paid;

  // The amount field starts empty; the outstanding balance is shown as a
  // placeholder (hint) rather than being pre-filled as an editable value.

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365 * 2)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _save() {
    final amount = double.tryParse(_amount.text.trim());
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter a valid amount');
      return;
    }
    if (amount > _balance + 0.001) {
      setState(() => _error =
          'Amount exceeds the outstanding balance of ${Fmt.money(_balance)}');
      return;
    }
    ref.read(paymentProvider.notifier).add(
          orderId: widget.order.id,
          amount: amount,
          type: PaymentType.balance,
          date: _date,
          method: _method,
          note: _note.text.trim().isEmpty ? null : _note.text.trim(),
        );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Payment of ${Fmt.money(amount)} recorded')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Text('Add Payment', style: theme.textTheme.headlineSmall),
          AppSpacing.gapMd,
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.tintOf(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                AppAmountRow(label: 'Total', amount: widget.order.totalAmount),
                AppAmountRow(label: 'Paid', amount: widget.paid),
                AppAmountRow(
                    label: 'Balance', amount: _balance, isBalance: true),
              ],
            ),
          ),
          AppSpacing.gapLg,
          TextField(
            controller: _amount,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Amount (₹)',
              hintText: _balance > 0 ? _balance.round().toString() : null,
              prefixIcon: const Icon(Icons.currency_rupee, size: 18),
            ),
          ),
          AppSpacing.gapMd,
          // Date and Payment Method share one row.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Date', style: theme.textTheme.bodySmall),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: _pickDate,
                      child: InputDecorator(
                        decoration: const InputDecoration(isDense: true),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today,
                                size: 16, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(Fmt.dayMonthYear.format(_date),
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Payment Method', style: theme.textTheme.bodySmall),
                    const SizedBox(height: 6),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'Cash', label: Text('Cash')),
                        ButtonSegment(value: 'UPI', label: Text('UPI')),
                      ],
                      selected: {_method},
                      showSelectedIcon: false,
                      style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? AppColors.success
                              : null,
                        ),
                        foregroundColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? Colors.white
                              : null,
                        ),
                      ),
                      onSelectionChanged: (s) =>
                          setState(() => _method = s.first),
                    ),
                  ],
                ),
              ),
            ],
          ),
          AppSpacing.gapMd,
          TextField(
            controller: _note,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Notes',
              hintText: 'Anything to remember about this payment…',
            ),
          ),
          if (_error != null) ...[
            AppSpacing.gapSm,
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
          AppSpacing.gapLg,
          AppButton(label: 'Save Payment', icon: Icons.check, onPressed: _save),
        ],
      ),
    );
  }
}
