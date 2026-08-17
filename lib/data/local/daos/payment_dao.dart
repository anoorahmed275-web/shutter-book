import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/payments_table.dart';

part 'payment_dao.g.dart';

@DriftAccessor(tables: [Payments])
class PaymentDao extends DatabaseAccessor<AppDatabase> with _$PaymentDaoMixin {
  PaymentDao(super.db);

  Future<void> insertRow(PaymentsCompanion row) => into(payments).insert(row);

  /// Every payment, across every order — added in Phase 2B for the
  /// dashboard stats. Deterministic order matches `watchForOrder`'s.
  Stream<List<PaymentRow>> watchAll() => (select(payments)
        ..where((t) => t.deletedAt.isNull())
        ..orderBy([
          (t) => OrderingTerm.desc(t.date),
          (t) => OrderingTerm.asc(t.id),
        ]))
      .watch();

  /// Newest-first by `date` — matches `PaymentNotifier.forOrder`'s existing
  /// sort (`lib/providers/payment_provider.dart:33-35`), with `id` as a
  /// deterministic tiebreaker for same-timestamp rows.
  Stream<List<PaymentRow>> watchForOrder(String orderId) => (select(payments)
        ..where((t) => t.orderId.equals(orderId) & t.deletedAt.isNull())
        ..orderBy([
          (t) => OrderingTerm.desc(t.date),
          (t) => OrderingTerm.asc(t.id),
        ]))
      .watch();

  Future<List<PaymentRow>> forOrder(String orderId) => (select(payments)
        ..where((t) => t.orderId.equals(orderId) & t.deletedAt.isNull())
        ..orderBy([
          (t) => OrderingTerm.desc(t.date),
          (t) => OrderingTerm.asc(t.id),
        ]))
      .get();
}
