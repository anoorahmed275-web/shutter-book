import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/orders_table.dart';

part 'order_dao.g.dart';

@DriftAccessor(tables: [Orders])
class OrderDao extends DatabaseAccessor<AppDatabase> with _$OrderDaoMixin {
  OrderDao(super.db);

  Future<void> insertRow(OrdersCompanion row) => into(orders).insert(row);

  Future<void> updateRow(OrdersCompanion row) =>
      (update(orders)..where((t) => t.id.equals(row.id.value))).write(row);

  Future<OrderRow?> findById(String id) => (select(orders)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .getSingleOrNull();

  /// Deterministic order (event date, then id) — replaces the undeclared
  /// Hive box-insertion order flagged in the Phase 1 audit §5d.
  Stream<List<OrderRow>> watchAll() => (select(orders)
        ..where((t) => t.deletedAt.isNull())
        ..orderBy([
          (t) => OrderingTerm.asc(t.eventDate),
          (t) => OrderingTerm.asc(t.id),
        ]))
      .watch();

  /// Replaces `OrderNotifier.forCustomer` (dead in the Hive layer) and the
  /// inline reimplementation at `customers_screen.dart:46-47`.
  Stream<List<OrderRow>> watchForCustomer(String customerId) =>
      (select(orders)
            ..where((t) =>
                t.customerId.equals(customerId) & t.deletedAt.isNull())
            ..orderBy([
              (t) => OrderingTerm.asc(t.eventDate),
              (t) => OrderingTerm.asc(t.id),
            ]))
          .watch();
}
