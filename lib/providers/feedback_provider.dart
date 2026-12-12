import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/feedback_entry.dart';
import 'hive_boxes.dart';

Box<FeedbackEntry> get _box => Hive.box<FeedbackEntry>(HiveBoxes.feedback);

/// Help & Support / Feedback submissions, stored on-device in Hive.
class FeedbackNotifier extends StateNotifier<List<FeedbackEntry>> {
  FeedbackNotifier() : super(_box.values.toList());

  FeedbackEntry submit({
    required String name,
    required String contact,
    required String subject,
    required String message,
  }) {
    final entry = FeedbackEntry(
      id: const Uuid().v4(),
      name: name.trim(),
      contact: contact.trim(),
      subject: subject.trim(),
      message: message.trim(),
    );
    _box.put(entry.id, entry);
    state = _box.values.toList();
    return entry;
  }

  /// Re-reads the box (after a backup import replaces its contents).
  void reload() => state = _box.values.toList();
}

final feedbackProvider =
    StateNotifierProvider<FeedbackNotifier, List<FeedbackEntry>>(
        (ref) => FeedbackNotifier());
