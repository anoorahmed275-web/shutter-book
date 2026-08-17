import '../models/customer.dart';

/// Abstract contract only — no implementation here. See
/// `lib/data/local/repositories/customer_repository_impl.dart` for the
/// SQLite-backed implementation.
///
/// Method surface is derived from `lib/providers/customer_provider.dart`'s
/// `CustomerNotifier` (`add`, `update`, `byId`) plus the plain
/// `ref.watch(customerProvider)` list reads used across
/// `customers_screen.dart`, `new_booking_form.dart`, and `calendar_screen.dart`.
abstract class CustomerRepository {
  /// Replaces `ref.watch(customerProvider)`. Ordered by name — the old Hive
  /// list had no explicit order (box insertion order); this fixes the
  /// undeclared-order hazard flagged in the Phase 1 audit (§5d).
  Stream<List<Customer>> watchAll();

  /// Stream-based id lookup, keyed by customer id. Exists specifically to
  /// replace the invalid build()-time synchronous lookup at
  /// `lib/screens/pipeline/pipeline_screen.dart:162`
  /// (`ref.watch(customerProvider.notifier).byId(...)` inside
  /// `_PipelineCard.build()`), which cannot survive an async repository —
  /// Phase 2B should watch this instead and index into the map.
  Stream<Map<String, Customer>> watchAllById();

  Future<Customer?> getById(String id);

  /// Matches `CustomerNotifier.add(...)`'s semantics.
  Future<Customer> create({
    required String name,
    required String phone,
    String? notes,
    String? ownerId,
  });

  /// Matches `CustomerNotifier.update(...)`'s semantics (dead code in the
  /// Hive layer today — 0 call sites — but ported for interface parity).
  Future<void> update(Customer customer);
}
