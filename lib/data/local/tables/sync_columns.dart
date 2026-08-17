import 'package:drift/drift.dart';

/// Mixin providing the exact sync-column set every synced entity table
/// carries, per the Phase 2A spec: client-generated UUID id, nullable
/// owner_id (multi-staff hedge, unused for now), created/updated
/// timestamps (UTC epoch millis), a soft-delete tombstone, and outbox-sync
/// bookkeeping. `Settings` and `OutboxEntries` deliberately do NOT use this
/// mixin — settings is device-local by explicit product decision, and the
/// outbox is itself the sync bookkeeping, not a synced entity.
mixin SyncColumns on Table {
  TextColumn get id => text()();
  TextColumn get ownerId => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  TextColumn get syncState => text().withDefault(const Constant('pending'))();
  IntColumn get lastSyncedAt => integer().nullable()();
  TextColumn get serverVersion => text().nullable()();
}
