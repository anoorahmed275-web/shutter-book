import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/feedback_entry.dart';
import '../services/api_client.dart';
import 'hive_boxes.dart';

Box<FeedbackEntry> get _box => Hive.box<FeedbackEntry>(HiveBoxes.feedback);

/// Help & Support / Feedback submissions. Stored locally and pushed to the
/// PVGApp backend.
class FeedbackNotifier extends StateNotifier<List<FeedbackEntry>> {
  FeedbackNotifier(this._api) : super(_box.values.toList());

  final ApiClient _api;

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
    unawaited(_push(entry));
    return entry;
  }

  Future<void> _push(FeedbackEntry entry) async {
    try {
      await _api.post('/feedback/', data: entry.toJson());
    } catch (e) {
      debugPrint('feedback push failed: $e');
    }
  }
}

final feedbackProvider =
    StateNotifierProvider<FeedbackNotifier, List<FeedbackEntry>>(
        (ref) => FeedbackNotifier(ref.watch(apiClientProvider)));
