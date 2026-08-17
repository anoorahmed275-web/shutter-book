import 'package:drift/drift.dart';

/// The outbox itself is a local queue, not a synced entity — its row `id`
/// never leaves the device, so a plain auto-increment integer key is
/// correct here (unlike the UUID identity every entity table uses).
@DataClassName('OutboxRow')
@TableIndex(name: 'idx_outbox_created_at', columns: {#createdAt})
class OutboxEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()();
  TextColumn get payload => text()();
  IntColumn get createdAt => integer()();
  IntColumn get attemptCount => integer().withDefault(const Constant(0))();
  IntColumn get lastAttemptAt => integer().nullable()();
  TextColumn get lastError => text().nullable()();
}
