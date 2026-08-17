import 'package:drift/drift.dart';

import 'sync_columns.dart';

@DataClassName('CustomerRow')
@TableIndex(name: 'idx_customers_sync_state', columns: {#syncState})
class Customers extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get phone => text()();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
