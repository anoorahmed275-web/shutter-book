import '../models/customer.dart';
import '../models/money.dart';
import '../models/order.dart';

/// Abstract contract only — no implementation here. See
/// `lib/data/local/repositories/order_repository_impl.dart`.
///
/// Method surface is derived from `lib/providers/order_provider.dart`'s
/// `OrderNotifier` (`add`, `updateStatus`, `update`, `byId`, `forCustomer`)
/// plus the plain `ref.watch(orderProvider)` list reads used across
/// `calendar_screen.dart`, `pipeline_screen.dart`, `customers_screen.dart`,
/// and `dashboard_provider.dart`.
abstract class OrderRepository {
  /// Replaces `ref.watch(orderProvider)`. Ordered by `eventDate` — the old
  /// Hive list relied on undeclared box-insertion order (Phase 1 audit §5d),
  /// which this makes explicit and deterministic.
  Stream<List<Order>> watchAll();

  /// Matches `OrderNotifier.forCustomer(customerId)`'s semantics — that
  /// method is dead code in the Hive layer (0 call sites;
  /// `customers_screen.dart:46-47` reimplements the same filter inline
  /// instead of calling it), but Phase 2B should use this stream instead
  /// of re-deriving the filter client-side.
  Stream<List<Order>> watchForCustomer(String customerId);

  Future<Order?> getById(String id);

  /// Creates a booking for an EXISTING customer. If [advanceAmount] is
  /// positive, an advance `Payment` row (`type: PaymentType.advance`) is
  /// written atomically alongside the order — this is the F6 resolution:
  /// the advance is a real payment, never a bare field.
  Future<Order> create({
    required String customerId,
    required List<String> eventTypes,
    required DateTime eventDate,
    String? venue,
    required Money totalAmount,
    Money advanceAmount = const Money.zero(),
    String? notes,
    List<String> documents = const [],
    String? ownerId,
  });

  /// Creates a brand-new customer AND their first order in ONE transaction.
  /// Replaces the non-atomic two-step write at
  /// `lib/screens/calendar/new_booking_form.dart:89-111`
  /// (`customerProvider.notifier.add(...)` followed by
  /// `orderProvider.notifier.add(...)`, with no transaction boundary
  /// between them today). Also writes the advance `Payment` row (if any)
  /// and all outbox entries inside the same transaction.
  Future<({Customer customer, Order order})> createWithNewCustomer({
    required String customerName,
    required String customerPhone,
    String? customerNotes,
    required List<String> eventTypes,
    required DateTime eventDate,
    String? venue,
    required Money totalAmount,
    Money advanceAmount = const Money.zero(),
    String? notes,
    List<String> documents = const [],
    String? ownerId,
  });

  /// Matches `OrderNotifier.updateStatus(orderId, status)`'s semantics.
  Future<void> updateStatus(String orderId, PipelineStatus status);

  /// Matches `OrderNotifier.update(...)`'s semantics (dead code in the Hive
  /// layer today — 0 call sites — but ported for interface parity).
  Future<void> update(Order order);
}
