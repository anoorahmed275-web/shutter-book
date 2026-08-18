import 'package:flutter/material.dart';

import '../domain/models/money.dart';

enum MoneySize { small, medium, large }

/// The one place a [Money] value gets rendered as text — always via
/// [Money.format()], never a locally-constructed `NumberFormat`.
class MoneyText extends StatelessWidget {
  const MoneyText(
    this.amount, {
    super.key,
    this.size = MoneySize.medium,
    this.color,
    this.fontWeight,
  });

  final Money amount;
  final MoneySize size;
  final Color? color;
  final FontWeight? fontWeight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final base = switch (size) {
      MoneySize.small => textTheme.bodyMedium,
      MoneySize.medium => textTheme.titleMedium,
      MoneySize.large => textTheme.headlineSmall,
    };

    return Text(
      amount.format(),
      style: base?.copyWith(
        color: color,
        fontWeight: fontWeight ?? FontWeight.w700,
      ),
    );
  }
}
