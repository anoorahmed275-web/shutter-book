import 'money.dart';

/// Mirrors `lib/models/order.dart`'s `PipelineStatus` enum exactly (same 5
/// values, same fixed order).
enum PipelineStatus { booked, shootDone, editing, ready, delivered }

extension PipelineStatusX on PipelineStatus {
  static const List<PipelineStatus> ordered = [
    PipelineStatus.booked,
    PipelineStatus.shootDone,
    PipelineStatus.editing,
    PipelineStatus.ready,
    PipelineStatus.delivered,
  ];

  PipelineStatus? get next {
    final i = ordered.indexOf(this);
    if (i == -1 || i == ordered.length - 1) return null;
    return ordered[i + 1];
  }

  /// snake_case wire/storage value — persisted as TEXT, never as an index.
  String get storageValue => switch (this) {
        PipelineStatus.booked => 'booked',
        PipelineStatus.shootDone => 'shoot_done',
        PipelineStatus.editing => 'editing',
        PipelineStatus.ready => 'ready',
        PipelineStatus.delivered => 'delivered',
      };

  static PipelineStatus fromStorageValue(String value) => switch (value) {
        'booked' => PipelineStatus.booked,
        'shoot_done' => PipelineStatus.shootDone,
        'editing' => PipelineStatus.editing,
        'ready' => PipelineStatus.ready,
        'delivered' => PipelineStatus.delivered,
        _ => throw ArgumentError('Unknown PipelineStatus storage value: $value'),
      };
}

/// Pure domain entity — no persistence annotations. Mirrors
/// `lib/models/order.dart`'s `Order`, with one deliberate schema change: it
/// does NOT carry `advanceAmount`. Per Phase 1 audit finding F6, the advance
/// is now always a real `Payment` row (`type: PaymentType.advance`) created
/// atomically alongside the order — see `OrderRepository.create`.
class Order {
  final String id;
  final String? ownerId;
  final String customerId;
  final List<String> eventTypes;
  final DateTime eventDate;
  final String? venue;
  final Money totalAmount;
  final String? notes;
  final PipelineStatus pipelineStatus;
  final List<String> documents;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Order({
    required this.id,
    this.ownerId,
    required this.customerId,
    required this.eventTypes,
    required this.eventDate,
    this.venue,
    required this.totalAmount,
    this.notes,
    this.pipelineStatus = PipelineStatus.booked,
    this.documents = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  Order copyWith({
    List<String>? eventTypes,
    DateTime? eventDate,
    String? venue,
    Money? totalAmount,
    String? notes,
    PipelineStatus? pipelineStatus,
    List<String>? documents,
    DateTime? updatedAt,
  }) {
    return Order(
      id: id,
      ownerId: ownerId,
      customerId: customerId,
      eventTypes: eventTypes ?? this.eventTypes,
      eventDate: eventDate ?? this.eventDate,
      venue: venue ?? this.venue,
      totalAmount: totalAmount ?? this.totalAmount,
      notes: notes ?? this.notes,
      pipelineStatus: pipelineStatus ?? this.pipelineStatus,
      documents: documents ?? this.documents,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
