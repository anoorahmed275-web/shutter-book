import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';

/// A label + money value row (e.g. `Total   ₹10,000`). Balance rows colour red
/// when outstanding, green when settled.
class AppAmountRow extends StatelessWidget {
  final String label;
  final double amount;
  final bool isBalance;

  const AppAmountRow({
    super.key,
    required this.label,
    required this.amount,
    this.isBalance = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isBalance
        ? (amount > 0 ? AppColors.danger : AppColors.success)
        : theme.colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          Text(
            Fmt.money(amount),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
