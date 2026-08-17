import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'daos/customer_dao.dart';
import 'daos/order_dao.dart';
import 'daos/payment_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/user_dao.dart';
import 'tables/customers_table.dart';
import 'tables/orders_table.dart';
import 'tables/outbox_table.dart';
import 'tables/payments_table.dart';
import 'tables/settings_table.dart';
import 'tables/users_table.dart';
import '../sync/outbox_dao.dart';

part 'app_database.g.dart';

/// The SQLite database, built alongside — not instead of — the existing
/// Hive boxes. Nothing in `lib/providers/`, `lib/screens/`, or
/// `lib/widgets/` references this yet; it is wired to nothing. Phase 2B
/// does the rewire.
@DriftDatabase(
  tables: [Users, Customers, Orders, Payments, Settings, OutboxEntries],
  daos: [UserDao, CustomerDao, OrderDao, PaymentDao, SettingsDao, OutboxDao],
)
class AppDatabase extends _$AppDatabase {
  /// Kept for tests, which open an in-memory executor directly.
  AppDatabase(super.executor);

  /// The real on-device database. Not called from `main()`/`initHive()` in
  /// this phase — nothing constructs this yet outside of tests.
  AppDatabase.defaults() : super(driftDatabase(name: 'shutterbook_sqlite'));

  @override
  int get schemaVersion => 1;
}
