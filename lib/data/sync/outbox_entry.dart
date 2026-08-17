/// The three write operations an outbox entry can represent. No `delete`
/// producer exists yet in this phase (nothing in the app deletes an
/// entity), but the shape is here so Phase 2B doesn't need a schema change
/// when soft-delete UI eventually lands.
enum OutboxOperation {
  create,
  update,
  delete;

  String get storageValue => switch (this) {
        OutboxOperation.create => 'create',
        OutboxOperation.update => 'update',
        OutboxOperation.delete => 'delete',
      };

  static OutboxOperation fromStorageValue(String value) => switch (value) {
        'create' => OutboxOperation.create,
        'update' => OutboxOperation.update,
        'delete' => OutboxOperation.delete,
        _ => throw ArgumentError('Unknown OutboxOperation storage value: $value'),
      };
}

/// Plain data shape for one durable outbox record — a pending local write
/// that a future (not-yet-built) sync engine will drain. This phase only
/// writes and reads these; nothing consumes them.
class OutboxEntry {
  final int? id;
  final String entityType;
  final String entityId;
  final OutboxOperation operation;
  final String payload;
  final DateTime createdAt;
  final int attemptCount;
  final DateTime? lastAttemptAt;
  final String? lastError;

  const OutboxEntry({
    this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payload,
    required this.createdAt,
    this.attemptCount = 0,
    this.lastAttemptAt,
    this.lastError,
  });
}
