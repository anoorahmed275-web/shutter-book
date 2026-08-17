import 'models/money.dart';
import 'models/order.dart';
import 'models/payment.dart';

/// The single canonical place `paid`/`balance`/"is this order settled"
/// gets computed anywhere in the new (SQLite-backed) layer.
///
/// Resolves Phase 1 audit finding F2: the old Hive-era code had two
/// competing formulas — `Order.balance` (`totalAmount - advanceAmount`,
/// `lib/models/order.dart:87`, ignoring `Payment` records entirely) and an
/// inline recomputation in `lib/screens/customers/customers_screen.dart:167-169`
/// that *did* subtract payments. Callers of the stale formula:
/// `lib/providers/dashboard_provider.dart:41-44`/`:70-73` and
/// `lib/screens/customers/customers_screen.dart:36-38`/`:48-49`.
///
/// This class has exactly one formula:
///   balance = totalAmount - sum(payments where deleted_at IS NULL)
///
/// Per F6, the advance is a real `Payment` (`type: PaymentType.advance`)
/// created atomically with the order, so it is already included in
/// `payments` and needs no special-casing here.
class OrderFinancials {
  final Money total;
  final List<Payment> payments;

  const OrderFinancials({required this.total, required this.payments});

  factory OrderFinancials.of(Order order, List<Payment> payments) {
    return OrderFinancials(total: order.totalAmount, payments: payments);
  }

  Money get paid =>
      payments.fold(const Money.zero(), (sum, p) => sum + p.amount);

  Money get balance => total - paid;

  bool get isPaidInFull => balance.isZeroOrNegative;

  bool get isOverpaid => balance.paise < 0;

  bool get hasOutstandingBalance => balance.isPositive;
}
