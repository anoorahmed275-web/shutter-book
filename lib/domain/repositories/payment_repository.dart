import '../models/money.dart';
import '../models/payment.dart';

/// Abstract contract only — no implementation here. See
/// `lib/data/local/repositories/payment_repository_impl.dart`.
///
/// Method surface is derived from `lib/providers/payment_provider.dart`'s
/// `PaymentNotifier` (`add`, `forOrder`). `totalForOrder` is intentionally
/// NOT ported: it was dead code in the Hive layer (0 call sites) and its
/// job is now done correctly by `OrderFinancials.paid`, which also fixes
/// F2 (the old `totalForOrder` summed payments correctly, but nothing ever
/// reconciled that with `Order.balance`'s stale formula).
abstract class PaymentRepository {
  /// Replaces `ref.watch(paymentProvider.notifier).forOrder(orderId)`.
  /// Stream-based specifically to replace the invalid build()-time
  /// synchronous call at
  /// `lib/screens/customers/customers_screen.dart:166`
  /// (inside `_OrderBlock.build()`), which cannot survive an async
  /// repository. Ordered newest-first by `date`, matching
  /// `PaymentNotifier.forOrder`'s existing sort
  /// (`lib/providers/payment_provider.dart:33-35`).
  Stream<List<Payment>> watchForOrder(String orderId);

  /// Every payment across every order. Added in Phase 2B — Phase 2A had no
  /// caller that needed the full set. Drives the dashboard's Pending
  /// Payments and This Month's Revenue stats, which (per F2 and the Phase
  /// 2B brief's intentional behaviour changes) must reconcile against
  /// every logged payment rather than a per-order snapshot.
  Stream<List<Payment>> watchAll();

  /// Matches `PaymentNotifier.add(...)`'s semantics. [type] defaults to
  /// [PaymentType.balance] to match every existing UI call site
  /// (`customers_screen.dart:287`) — no screen has ever constructed an
  /// advance payment directly; advances are created by
  /// `OrderRepository.create`/`createWithNewCustomer` instead (F6).
  Future<Payment> add({
    required String orderId,
    required Money amount,
    PaymentType type = PaymentType.balance,
    DateTime? date,
    String? ownerId,
  });
}
