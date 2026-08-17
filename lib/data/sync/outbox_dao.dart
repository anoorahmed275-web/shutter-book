import 'package:drift/drift.dart';

import '../local/app_database.dart';
import '../local/tables/outbox_table.dart';
import 'outbox_entry.dart';

part 'outbox_dao.g.dart';

/// Write + read only, per the Phase 2A spec — no drain loop, no retry
/// scheduler, no network call. Every mutating repository method inserts
/// exactly one row here, in the SAME drift transaction as the entity write
/// it accompanies (see `lib/data/local/repositories/`). Nothing consumes
/// these rows yet.
@DriftAccessor(tables: [OutboxEntries])
class OutboxDao extends DatabaseAccessor<AppDatabase> with _$OutboxDaoMixin {
  OutboxDao(super.db);

  Future<int> insertEntry({
    required String entityType,
    required String entityId,
    required OutboxOperation operation,
    required String payload,
    required DateTime createdAt,
  }) {
    return into(outboxEntries).insert(OutboxEntriesCompanion.insert(
      entityType: entityType,
      entityId: entityId,
      operation: operation.storageValue,
      payload: payload,
      createdAt: createdAt.toUtc().millisecondsSinceEpoch,
    ));
  }

  /// Oldest-first — the order a drain loop would eventually process them
  /// in, even though nothing drains them in this phase.
  Future<List<OutboxRow>> readAll() =>
      (select(outboxEntries)..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .get();

  Future<int> countAll() =>
      select(outboxEntries).get().then((rows) => rows.length);
}
