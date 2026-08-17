import 'package:intl/intl.dart';

/// Integer-paise money value. Every arithmetic and comparison operation
/// here stays in whole-number paise so financial figures never pick up
/// floating-point rounding error.
class Money implements Comparable<Money> {
  final int paise;

  const Money(this.paise);
  const Money.zero() : paise = 0;

  /// Builds a [Money] from a whole-rupee integer amount (e.g. form input
  /// already parsed to rupees). No fractional-rupee input is supported —
  /// the app has never collected paise-level amounts.
  factory Money.fromRupees(int rupees) => Money(rupees * 100);

  Money operator +(Money other) => Money(paise + other.paise);
  Money operator -(Money other) => Money(paise - other.paise);

  bool operator >(Money other) => paise > other.paise;
  bool operator <(Money other) => paise < other.paise;
  bool operator >=(Money other) => paise >= other.paise;
  bool operator <=(Money other) => paise <= other.paise;

  bool get isPositive => paise > 0;
  bool get isZero => paise == 0;
  bool get isZeroOrNegative => paise <= 0;

  static final NumberFormat _format = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  /// Rounds to the nearest whole rupee (matching the app's existing
  /// decimalDigits: 0 display) using only integer arithmetic.
  int get _roundedRupees {
    final sign = paise < 0 ? -1 : 1;
    final abs = paise.abs();
    return sign * ((abs + 50) ~/ 100);
  }

  /// Formats using the same locale/symbol/precision the app already shows
  /// (`NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0)`
  /// in `lib/screens/home/home_screen.dart:9` and
  /// `lib/screens/customers/customers_screen.dart:12-13`).
  String format() => _format.format(_roundedRupees);

  @override
  bool operator ==(Object other) => other is Money && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  String toString() => format();
}
