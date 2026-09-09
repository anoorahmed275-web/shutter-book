import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/order.dart';
import 'customer_provider.dart';
import 'order_provider.dart';
import 'settings_provider.dart';

/// A single reminder/alert surfaced in the Notifications screen.
class ReminderItem {
  /// Stable id (order + kind) so a dismissal sticks across rebuilds.
  final String id;
  final String title;
  final String subtitle;
  final DateTime when;
  final ReminderKind kind;

  const ReminderItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.when,
    required this.kind,
  });
}

enum ReminderKind { upcoming, followUp }

/// Centralized, easily-tweakable reminder rules. The prototype surfaces:
///  * Upcoming shoots — one day before the event.
///  * Follow-up nudges ~3 and ~6 months after a past event.
///
/// Keeping the offsets here (instead of scattering date math across screens)
/// means the exact rule can be changed in one place later.
class ReminderConfig {
  const ReminderConfig({
    this.followUpMonths = const [3, 6],
    this.followUpWindowDays = 7,
  });

  final List<int> followUpMonths;
  final int followUpWindowDays;
}

const _config = ReminderConfig();

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Orders whose event date is today.
final todaysOrdersProvider = Provider<List<Order>>((ref) {
  final orders = ref.watch(orderProvider);
  final now = DateTime.now();
  return orders.where((o) => _sameDay(o.eventDate, now)).toList()
    ..sort((a, b) => a.eventDate.compareTo(b.eventDate));
});

/// All reminders for the Notifications screen. Returns nothing when
/// notifications are disabled, and hides any the user has dismissed.
final remindersProvider = Provider<List<ReminderItem>>((ref) {
  if (!ref.watch(notificationsEnabledProvider)) return [];
  final dismissed = ref.watch(dismissedRemindersProvider);
  final orders = ref.watch(orderProvider);
  final customerNotifier = ref.watch(customerProvider.notifier);
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final items = <ReminderItem>[];

  String nameFor(String customerId) =>
      customerNotifier.byId(customerId)?.name ?? 'Customer';

  // Upcoming shoots — remind one day before the event, not on the day itself.
  final tomorrow = today.add(const Duration(days: 1));
  for (final o in orders.where((o) => _sameDay(o.eventDate, tomorrow))) {
    items.add(ReminderItem(
      id: 'upcoming-${o.id}',
      title: "Tomorrow's shoot: ${nameFor(o.customerId)}",
      subtitle: o.eventTypes.isNotEmpty ? o.eventTypes.join(', ') : 'Booking',
      when: o.eventDate,
      kind: ReminderKind.upcoming,
    ));
  }

  // Follow-up nudges for past events at the configured month offsets.
  for (final months in _config.followUpMonths) {
    for (final o in orders) {
      final target = DateTime(
          o.eventDate.year, o.eventDate.month + months, o.eventDate.day);
      final diff = today
          .difference(DateTime(target.year, target.month, target.day))
          .inDays;
      if (diff >= 0 && diff < _config.followUpWindowDays) {
        items.add(ReminderItem(
          id: 'fu-$months-${o.id}',
          title: '$months-month follow-up: ${nameFor(o.customerId)}',
          subtitle:
              'Reconnect about their ${o.eventTypes.isNotEmpty ? o.eventTypes.first : 'event'}',
          when: target,
          kind: ReminderKind.followUp,
        ));
      }
    }
  }

  items.sort((a, b) => a.when.compareTo(b.when));
  return items.where((i) => !dismissed.contains(i.id)).toList();
});
