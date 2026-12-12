import 'package:hive/hive.dart';

part 'order.g.dart';

/// Booking pipeline stage. Matches the HTML's three display-only stages.
@HiveType(typeId: 10)
enum PipelineStatus {
  @HiveField(0)
  booked,
  @HiveField(1)
  ready,
  @HiveField(2)
  delivered,
}

extension PipelineStatusX on PipelineStatus {
  static const List<PipelineStatus> ordered = [
    PipelineStatus.booked,
    PipelineStatus.ready,
    PipelineStatus.delivered,
  ];

  PipelineStatus? get next {
    final i = ordered.indexOf(this);
    if (i == -1 || i == ordered.length - 1) return null;
    return ordered[i + 1];
  }
}

/// A single event within a booking. A booking (Order) may span several events,
/// each with its own date, category label(s), services and venue. Mirrors the
/// `events[]` entries in the HTML spec.
@HiveType(typeId: 12)
class EventItem {
  @HiveField(0)
  DateTime date;

  @HiveField(1)
  List<String> types;

  @HiveField(2)
  List<String> services;

  @HiveField(3)
  String? venue;

  EventItem({
    required this.date,
    List<String>? types,
    List<String>? services,
    this.venue,
  })  : types = types ?? [],
        services = services ?? [];

  /// Display label for the event's category(ies), e.g. "Wedding + Reception".
  String get label => types.isNotEmpty ? types.join(' + ') : 'Booking';

  factory EventItem.fromJson(Map<String, dynamic> json) => EventItem(
        date: DateTime.parse(json['date'] as String),
        types: (json['types'] as List?)?.cast<String>() ?? const [],
        services: (json['services'] as List?)?.cast<String>() ?? const [],
        venue: json['venue'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'date': date.toUtc().toIso8601String(),
        'types': types,
        'services': services,
        'venue': venue,
      };
}

@HiveType(typeId: 2)
class Order extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String customerId;

  @HiveField(2)
  List<String> eventTypes;

  @HiveField(3)
  DateTime eventDate;

  @HiveField(4)
  String? venue;

  @HiveField(5)
  double totalAmount;

  @HiveField(6)
  double advanceAmount;

  @HiveField(7)
  String? notes;

  @HiveField(8)
  PipelineStatus pipelineStatus;

  @HiveField(9)
  List<String>? documents;

  @HiveField(10)
  DateTime createdAt;

  /// Human-facing booking code, e.g. "PVG20260001".
  @HiveField(11)
  String orderCode;

  /// Date the booking was made (distinct from the event date).
  @HiveField(12)
  DateTime? bookingDate;

  /// Aggregate services across all events (Videography/Photography/Drone/LED).
  @HiveField(13)
  List<String>? services;

  /// Per-event breakdown. When empty, the order is a single-event booking
  /// described by [eventDate]/[eventTypes].
  @HiveField(14)
  List<EventItem>? events;

  /// When set, the order is in the Recycle Bin (soft-deleted). It is hidden
  /// from every list and permanently purged 30 days after this timestamp.
  @HiveField(15)
  DateTime? deletedAt;

  Order({
    required this.id,
    required this.customerId,
    required this.eventTypes,
    DateTime? eventDate,
    this.venue,
    required this.totalAmount,
    required this.advanceAmount,
    this.notes,
    this.pipelineStatus = PipelineStatus.booked,
    this.documents,
    DateTime? createdAt,
    this.orderCode = '',
    this.bookingDate,
    this.services,
    this.events,
    this.deletedAt,
  })  : eventDate = eventDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  double get balance => totalAmount - advanceAmount;

  /// The stage shown to the user. A booking auto-advances to In Progress once
  /// its event day has ended (11:59:59 pm on the event date). Completed is set
  /// manually via [OrderNotifier.updateStatus] and, once set, always wins.
  PipelineStatus get effectiveStatus {
    if (pipelineStatus == PipelineStatus.delivered) {
      return PipelineStatus.delivered;
    }
    final endOfEventDay =
        DateTime(eventDate.year, eventDate.month, eventDate.day, 23, 59, 59);
    if (!DateTime.now().isBefore(endOfEventDay)) {
      return PipelineStatus.ready;
    }
    return PipelineStatus.booked;
  }

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: json['id'] as String,
        customerId: json['customerId'] as String,
        eventTypes: (json['eventTypes'] as List?)?.cast<String>() ?? const [],
        eventDate: json['eventDate'] != null
            ? DateTime.parse(json['eventDate'] as String)
            : null,
        venue: json['venue'] as String?,
        // DRF renders DecimalField as a string ("120000.00").
        totalAmount: double.parse((json['totalAmount'] ?? 0).toString()),
        advanceAmount: double.parse((json['advanceAmount'] ?? 0).toString()),
        notes: json['notes'] as String?,
        pipelineStatus: PipelineStatus.values.firstWhere(
          (s) => s.name == json['pipelineStatus'],
          orElse: () => PipelineStatus.booked,
        ),
        documents: (json['documents'] as List?)?.cast<String>(),
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'] as String)
            : null,
        orderCode: (json['orderCode'] as String?) ?? '',
        bookingDate: json['bookingDate'] != null
            ? DateTime.parse(json['bookingDate'] as String)
            : null,
        services: (json['services'] as List?)?.cast<String>(),
        events: (json['events'] as List?)
            ?.map((e) => EventItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        deletedAt: json['deletedAt'] != null
            ? DateTime.parse(json['deletedAt'] as String)
            : null,
      );

  /// Backup payload (every stored field, including Recycle Bin state).
  Map<String, dynamic> toJson() => {
        'id': id,
        'customerId': customerId,
        'eventTypes': eventTypes,
        'eventDate': eventDate.toUtc().toIso8601String(),
        'venue': venue,
        'totalAmount': totalAmount,
        'advanceAmount': advanceAmount,
        'notes': notes,
        'pipelineStatus': pipelineStatus.name,
        'documents': documents,
        'bookingDate': bookingDate?.toUtc().toIso8601String(),
        'services': services,
        'events': events?.map((e) => e.toJson()).toList(),
        'orderCode': orderCode,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'deletedAt': deletedAt?.toUtc().toIso8601String(),
      };

  /// The event breakdown to render: the explicit [events] list when present,
  /// otherwise a single synthesized line from the top-level fields.
  /// Mirrors the HTML `eventLines(o)` helper.
  List<EventItem> get eventLines {
    if (events != null && events!.isNotEmpty) return events!;
    return [
      EventItem(
        date: eventDate,
        types: eventTypes,
        services: services ?? const [],
        venue: venue,
      ),
    ];
  }
}
