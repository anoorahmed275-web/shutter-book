import 'dart:convert';
import 'dart:io';

import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../models/category.dart';
import '../models/customer.dart';
import '../models/feedback_entry.dart';
import '../models/order.dart';
import '../models/payment.dart';
import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../providers/category_provider.dart';
import '../providers/customer_provider.dart';
import '../providers/feedback_provider.dart';
import '../providers/hive_boxes.dart';
import '../providers/order_provider.dart';
import '../providers/payment_provider.dart';
import '../providers/settings_provider.dart';

/// Raised when a file cannot be imported, with a user-presentable message.
class BackupException implements Exception {
  BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Counts shown to the user after an import.
class BackupSummary {
  const BackupSummary({
    required this.customers,
    required this.orders,
    required this.payments,
    required this.categories,
  });
  final int customers;
  final int orders;
  final int payments;
  final int categories;
}

/// Exports every Hive box (accounts, customers, bookings incl. Recycle Bin,
/// payments, categories, feedback) plus preferences to a single JSON file, and
/// restores such a file onto this device.
class BackupService {
  BackupService._();

  static const format = 'pvg-app-backup';
  static const version = 1;

  /// Settings-box keys that travel with a backup. The session key decides who
  /// is logged in after an import; theme/notification keys are preferences.
  static const _prefKeys = ['isDark', 'notifyEnabled', 'dismissedReminders'];
  static const _sessionKey = 'activeUserId';

  // --- Export -------------------------------------------------------------

  /// The complete backup as a JSON-encodable map.
  static Map<String, dynamic> buildBackup() {
    final settings = Hive.box(HiveBoxes.settings);
    return {
      'format': format,
      'version': version,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'activeUserId': settings.get(_sessionKey),
      'preferences': {
        for (final k in _prefKeys)
          if (settings.containsKey(k)) k: settings.get(k),
      },
      'users': [
        for (final u in Hive.box<User>(HiveBoxes.users).values) u.toJson()
      ],
      'customers': [
        for (final c in Hive.box<Customer>(HiveBoxes.customers).values)
          c.toJson()
      ],
      'orders': [
        for (final o in Hive.box<Order>(HiveBoxes.orders).values) o.toJson()
      ],
      'payments': [
        for (final p in Hive.box<Payment>(HiveBoxes.payments).values) p.toJson()
      ],
      'categories': [
        for (final c in Hive.box<Category>(HiveBoxes.categories).values)
          c.toJson()
      ],
      'feedback': [
        for (final f in Hive.box<FeedbackEntry>(HiveBoxes.feedback).values)
          f.toJson()
      ],
    };
  }

  /// Suggested file name, e.g. `PVG-Backup-2026-12-11-1955.json`.
  static String fileName() =>
      'PVG-Backup-${DateFormat('yyyy-MM-dd-HHmm').format(DateTime.now())}.json';

  /// UTF-8 bytes of the backup (pretty-printed so it stays human-readable).
  static Uint8List exportBytes() => Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(buildBackup())));

  /// Writes the backup to the app's temporary directory (for the share sheet).
  static Future<File> writeTempFile() async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${fileName()}');
    await file.writeAsBytes(exportBytes(), flush: true);
    return file;
  }

  // --- Import -------------------------------------------------------------

  /// Parses and validates a backup file completely, without touching the
  /// device's data. Throws [BackupException] if anything is wrong, so a bad
  /// file never leaves the app half-restored.
  static ParsedBackup parse(Uint8List bytes) {
    final dynamic root;
    try {
      root = jsonDecode(utf8.decode(bytes));
    } catch (_) {
      throw BackupException('This file is not a valid JSON backup.');
    }
    if (root is! Map || root['format'] != format) {
      throw BackupException('This file is not a PVG App backup.');
    }
    final v = root['version'];
    if (v is! int || v > version) {
      throw BackupException(
          'This backup was made by a newer version of the app. Please update the app and try again.');
    }

    List<T> list<T>(String key, T Function(Map<String, dynamic>) f) {
      final raw = root[key];
      if (raw == null) return <T>[];
      if (raw is! List) throw BackupException('The backup is damaged ($key).');
      try {
        return [for (final e in raw) f(Map<String, dynamic>.from(e as Map))];
      } catch (_) {
        throw BackupException('The backup is damaged ($key).');
      }
    }

    final prefs = root['preferences'];
    return ParsedBackup(
      activeUserId: root['activeUserId'] as String?,
      preferences:
          prefs is Map ? Map<String, dynamic>.from(prefs) : <String, dynamic>{},
      users: list('users', User.fromJson),
      customers: list('customers', Customer.fromJson),
      orders: list('orders', Order.fromJson),
      payments: list('payments', Payment.fromJson),
      categories: list('categories', Category.fromJson),
      feedback: list('feedback', FeedbackEntry.fromJson),
    );
  }

  /// Replaces all data on this device with [backup] and refreshes every
  /// provider so the app shows the restored data immediately.
  static Future<BackupSummary> restore(
      WidgetRef ref, ParsedBackup backup) async {
    if (backup.users.isEmpty) {
      throw BackupException('The backup has no studio account to restore.');
    }

    // Whoever is signed in now stays signed in if their account is in the
    // backup; otherwise the backup's own account is used.
    final currentId = ref.read(sessionProvider);
    final ids = {for (final u in backup.users) u.id};
    final sessionId = ids.contains(currentId)
        ? currentId!
        : ids.contains(backup.activeUserId)
            ? backup.activeUserId!
            : backup.users.first.id;

    Future<void> replace<T>(
        String name, List<T> items, String Function(T) id) async {
      final box = Hive.box<T>(name);
      await box.clear();
      await box.putAll({for (final i in items) id(i): i});
    }

    await replace<User>(HiveBoxes.users, backup.users, (u) => u.id);
    await replace<Customer>(HiveBoxes.customers, backup.customers, (c) => c.id);
    await replace<Order>(HiveBoxes.orders, backup.orders, (o) => o.id);
    await replace<Payment>(HiveBoxes.payments, backup.payments, (p) => p.id);
    await replace<Category>(
        HiveBoxes.categories, backup.categories, (c) => c.id);
    await replace<FeedbackEntry>(
        HiveBoxes.feedback, backup.feedback, (f) => f.id);

    final settings = Hive.box(HiveBoxes.settings);
    for (final k in _prefKeys) {
      if (backup.preferences.containsKey(k)) {
        await settings.put(k, backup.preferences[k]);
      }
    }
    await settings.put(_sessionKey, sessionId);

    // Rebuild every provider from the freshly written boxes.
    ref
      ..invalidate(sessionProvider)
      ..invalidate(currentUserProvider)
      ..invalidate(themeModeProvider)
      ..invalidate(notificationsEnabledProvider)
      ..invalidate(dismissedRemindersProvider)
      ..invalidate(customerProvider)
      ..invalidate(orderProvider)
      ..invalidate(paymentProvider)
      ..invalidate(categoryProvider)
      ..invalidate(feedbackProvider);

    return BackupSummary(
      customers: backup.customers.length,
      orders: backup.orders.where((o) => o.deletedAt == null).length,
      payments: backup.payments.length,
      categories: backup.categories.length,
    );
  }
}

/// A validated backup held in memory until the user confirms the import.
class ParsedBackup {
  ParsedBackup({
    required this.activeUserId,
    required this.preferences,
    required this.users,
    required this.customers,
    required this.orders,
    required this.payments,
    required this.categories,
    required this.feedback,
  });

  final String? activeUserId;
  final Map<String, dynamic> preferences;
  final List<User> users;
  final List<Customer> customers;
  final List<Order> orders;
  final List<Payment> payments;
  final List<Category> categories;
  final List<FeedbackEntry> feedback;
}
