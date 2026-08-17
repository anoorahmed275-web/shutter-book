import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/customers_table.dart';

part 'customer_dao.g.dart';

@DriftAccessor(tables: [Customers])
class CustomerDao extends DatabaseAccessor<AppDatabase>
    with _$CustomerDaoMixin {
  CustomerDao(super.db);

  Future<void> insertRow(CustomersCompanion row) =>
      into(customers).insert(row);

  Future<void> updateRow(CustomersCompanion row) =>
      (update(customers)..where((t) => t.id.equals(row.id.value))).write(row);

  Future<CustomerRow?> findById(String id) => (select(customers)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .getSingleOrNull();

  /// Deterministic order (name, then id as a tiebreaker) — replaces the
  /// undeclared Hive box-insertion order flagged in the Phase 1 audit §5d.
  Stream<List<CustomerRow>> watchAll() => (select(customers)
        ..where((t) => t.deletedAt.isNull())
        ..orderBy([(t) => OrderingTerm.asc(t.name), (t) => OrderingTerm.asc(t.id)]))
      .watch();
}
