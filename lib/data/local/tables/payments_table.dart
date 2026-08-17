import 'package:drift/drift.dart';

import 'sync_columns.dart';

@DataClassName('PaymentRow')
@TableIndex(name: 'idx_payments_sync_state', columns: {#syncState})
@TableIndex(name: 'idx_payments_order_id', columns: {#orderId})
class Payments extends Table with SyncColumns {
  TextColumn get orderId => text()();
  IntColumn get amountPaise => integer()();
  IntColumn get date => integer()();
  TextColumn get type => text()();

  @override
  Set<Column> get primaryKey => {id};
}
