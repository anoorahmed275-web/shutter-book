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
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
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
  DateTime _date = DateTime.now();
  String _method = 'Cash';
  String? _error;

  double get _balance => widget.order.totalAmount - widget.paid;

  @override
  void initState() {
    super.initState();
    // Pre-fill with the outstanding balance, like the HTML form.
    _amount.text = _balance > 0 ? _balance.round().toString() : '';
  }

  @override
  void dispose() {
    _amount.dispose();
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
        );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Payment of ${Fmt.money(amount)} recorded')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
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
              color: AppColors.primaryLight,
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
              hintText: 'Up to ${Fmt.money(_balance)}',
              prefixIcon: const Icon(Icons.currency_rupee, size: 18),
            ),
          ),
          AppSpacing.gapMd,
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Date'),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today,
                            size: 16, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text(Fmt.dayMonthYear.format(_date)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.gapMd,
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Payment Method', style: theme.textTheme.bodySmall),
          ),
          const SizedBox(height: 6),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Cash', label: Text('Cash')),
              ButtonSegment(value: 'UPI', label: Text('UPI')),
            ],
            selected: {_method},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _method = s.first),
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
