import 'package:drift/drift.dart';

import 'sync_columns.dart';

@DataClassName('UserRow')
@TableIndex(name: 'idx_users_sync_state', columns: {#syncState})
class Users extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get email => text()();
  TextColumn get phone => text()();
  TextColumn get passwordHash => text()();

  @override
  Set<Column> get primaryKey => {id};
}
