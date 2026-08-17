import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// `eventTypesJson`/`documentsJson` hold JSON-encoded `List<String>` — see
/// the Phase 2A summary for the tradeoff against a child table.
/// `pipelineStatus` and money are stored as their raw wire values (TEXT
/// snake_case / INTEGER paise); translation to/from domain enums and
/// [Money] happens entirely in `lib/data/local/mappers/order_mapper.dart`,
/// not here — this table stays a plain schema definition.
@DataClassName('OrderRow')
@TableIndex(name: 'idx_orders_sync_state', columns: {#syncState})
@TableIndex(name: 'idx_orders_customer_id', columns: {#customerId})
@TableIndex(name: 'idx_orders_event_date', columns: {#eventDate})
class Orders extends Table with SyncColumns {
  TextColumn get customerId => text()();
  TextColumn get eventTypesJson => text()();
  IntColumn get eventDate => integer()();
  TextColumn get venue => text().nullable()();
  IntColumn get totalPaise => integer()();
  TextColumn get notes => text().nullable()();
  TextColumn get pipelineStatus => text()();
  TextColumn get documentsJson => text()();

  @override
  Set<Column> get primaryKey => {id};
}
