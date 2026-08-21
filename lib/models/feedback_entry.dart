import 'package:hive/hive.dart';

part 'feedback_entry.g.dart';

/// Locally-stored Help & Support / Feedback submission. There is no backend in
/// this prototype, so submissions are persisted to Hive only.
@HiveType(typeId: 5)
class FeedbackEntry extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String contact;

  @HiveField(3)
  String subject;

  @HiveField(4)
  String message;

  @HiveField(5)
  DateTime createdAt;

  FeedbackEntry({
    required this.id,
    required this.name,
    required this.contact,
    required this.subject,
    required this.message,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}
