import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/order.dart';
import '../providers/customer_provider.dart';
import '../providers/hive_boxes.dart';
import '../providers/order_provider.dart';
import '../providers/settings_provider.dart';
import '../screens/orders/order_detail_screen.dart';

/// Phone (system tray) reminders for bookings, scheduled on-device with
/// Android alarms. No server or internet is needed, and they fire even when
/// the app is closed. They mirror the in-app rules in `reminder_provider.dart`:
///  * Shoot tomorrow: the day before the event.
///  * Follow-ups: 3 and 6 months after the event.
/// All of them fire at [reminderHour]:00 local time.
class ReminderScheduler {
  ReminderScheduler._();

  static const reminderHour = 9;
  static const followUpMonths = [3, 6];

  /// Android (and some OEMs, e.g. Samsung) cap an app at ~500 pending alarms,
  /// so only the soonest ones are scheduled. The rest are picked up by later
  /// syncs (every app launch and every booking change).
  static const _maxScheduled = 400;

  static const _channel = AndroidNotificationDetails(
    'booking_reminders',
    'Booking reminders',
    channelDescription: 'Shoot reminders and customer follow-ups',
    importance: Importance.high,
    priority: Priority.high,
  );

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// Global navigator so a tapped notification can open the order.
  static final navigatorKey = GlobalKey<NavigatorState>();

  /// Order id from the notification that launched the app, opened once the
  /// home screen is up (see [openPendingOrder]).
  static String? _launchOrderId;

  static bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Call once from `main()` before `runApp`.
  static Future<void> init() async {
    if (!_supported) return;
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (r) => _openOrder(r.payload),
      );
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _launchOrderId = launch!.notificationResponse?.payload;
      }
      _ready = true;
    } catch (e) {
      debugPrint('ReminderScheduler.init failed: $e');
    }
  }

  /// Asks for the Android 13+ notification permission (no-op if granted).
  static Future<void> requestPermission() async {
    if (!_ready) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  /// Opens the order from a launch notification. Called by the splash screen
  /// right after it shows the home screen.
  static void openPendingOrder() {
    final id = _launchOrderId;
    _launchOrderId = null;
    _openOrder(id);
  }

  static void _openOrder(String? orderId) {
    if (orderId == null || orderId.isEmpty) return;
    // Logged out: just open the app, don't show an order over the login.
    if (Hive.box(HiveBoxes.settings).get('activeUserId') == null) return;
    navigatorKey.currentState?.push(MaterialPageRoute(
      builder: (_) => OrderDetailScreen(orderId: orderId),
    ));
  }

  /// Replaces every pending reminder with a fresh set built from [orders].
  /// Already-shown notifications in the tray are left alone.
  static Future<void> sync({
    required bool enabled,
    required List<Order> orders,
    required Set<String> dismissed,
    required String Function(String customerId) nameFor,
  }) async {
    if (!_ready) return;
    try {
      await _plugin.cancelAllPendingNotifications();
      if (!enabled) return;

      final now = DateTime.now();
      final items = <_Reminder>[];
      String what(Order o) =>
          o.eventTypes.isNotEmpty ? o.eventTypes.join(', ') : 'Booking';

      for (final o in orders) {
        final d = o.eventDate;
        // Same ids as the in-app list, so a dismissed reminder stays quiet.
        items.add(_Reminder(
          key: 'upcoming-${o.id}',
          at: DateTime(d.year, d.month, d.day - 1, reminderHour),
          title: "Tomorrow's shoot: ${nameFor(o.customerId)}",
          body: what(o),
          orderId: o.id,
        ));
        for (final m in followUpMonths) {
          items.add(_Reminder(
            key: 'fu-$m-${o.id}',
            at: DateTime(d.year, d.month + m, d.day, reminderHour),
            title: '$m-month follow-up: ${nameFor(o.customerId)}',
            body:
                'Reconnect about their ${o.eventTypes.isNotEmpty ? o.eventTypes.first : 'event'}',
            orderId: o.id,
          ));
        }
      }

      final upcoming = items
          .where((r) => r.at.isAfter(now) && !dismissed.contains(r.key))
          .toList()
        ..sort((a, b) => a.at.compareTo(b.at));

      for (final r in upcoming.take(_maxScheduled)) {
        await _plugin.zonedSchedule(
          id: _idFor(r.key),
          title: r.title,
          body: r.body,
          payload: r.orderId,
          // Local wall-clock time converted to an absolute instant. A time
          // zone change is corrected by the next sync (on app launch).
          scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
          notificationDetails: const NotificationDetails(android: _channel),
          // Inexact: no "exact alarm" permission needed; may fire a few
          // minutes after 9:00 when the phone is idle.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      debugPrint('ReminderScheduler.sync failed: $e');
    }
  }

  /// Stable 31-bit notification id from a reminder key (FNV-1a).
  static int _idFor(String key) {
    var h = 0x811c9dc5;
    for (final c in key.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xffffffff;
    }
    return h & 0x7fffffff;
  }
}

class _Reminder {
  const _Reminder({
    required this.key,
    required this.at,
    required this.title,
    required this.body,
    required this.orderId,
  });

  final String key;
  final DateTime at;
  final String title;
  final String body;
  final String orderId;
}

/// Keeps phone reminders in step with the data: re-syncs whenever bookings,
/// customers, the Allow Notifications toggle or dismissals change (this also
/// covers add/edit/delete/restore and backup import). Watched by the app root.
final reminderSyncProvider = Provider<void>((ref) {
  final enabled = ref.watch(notificationsEnabledProvider);
  final orders = ref.watch(orderProvider);
  ref.watch(customerProvider);
  final dismissed = ref.watch(dismissedRemindersProvider);
  final customers = ref.read(customerProvider.notifier);

  // Debounce bursts of changes (e.g. bulk delete, backup import).
  final timer = Timer(const Duration(milliseconds: 500), () {
    ReminderScheduler.sync(
      enabled: enabled,
      orders: orders,
      dismissed: dismissed,
      nameFor: (id) => customers.byId(id)?.name ?? 'Customer',
    );
  });
  ref.onDispose(timer.cancel);
});
