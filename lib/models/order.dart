import 'package:hive/hive.dart';

part 'order.g.dart';

@HiveType(typeId: 10)
enum PipelineStatus {
  @HiveField(0)
  booked,
  @HiveField(1)
  shootDone,
  @HiveField(2)
  editing,
  @HiveField(3)
  ready,
  @HiveField(4)
  delivered,
}

extension PipelineStatusX on PipelineStatus {
  /// Ordered column list — used to build the Kanban board and to compute
  /// "next stage" for the "Move to [Next Stage]" action.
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
  })  : eventDate = eventDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  double get balance => totalAmount - advanceAmount;
}
