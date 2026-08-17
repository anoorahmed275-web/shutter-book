import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/money.dart';
import '../domain/models/order.dart';
import '../domain/models/payment.dart';
import '../domain/order_financials.dart';
import 'order_controllers.dart';
import 'payment_controllers.dart';

class DashboardStats {
  final int thisWeeksShootsCount;
  final int pendingPaymentsCount;
  final Money pendingPaymentsTotal;
  final int thisMonthsBookingsCount;
  final Money thisMonthsRevenue;

  const DashboardStats({
    required this.thisWeeksShootsCount,
    required this.pendingPaymentsCount,
    required this.pendingPaymentsTotal,
    required this.thisMonthsBookingsCount,
    required this.thisMonthsRevenue,
  });
}

DateTime _startOfWeek(DateTime d) {
  final day = DateTime(d.year, d.month, d.day);
  return day.subtract(Duration(days: day.weekday - 1)); // Monday start
}

DashboardStats _computeStats(List<Order> orders, List<Payment> allPayments) {
  final now = DateTime.now();
  final weekStart = _startOfWeek(now);
  final weekEnd = weekStart.add(const Duration(days: 7));

  final thisWeeksShoots = orders
      .where((o) => !o.eventDate.isBefore(weekStart) && o.eventDate.isBefore(weekEnd))
      .length;

  final paymentsByOrder = <String, List<Payment>>{};
  for (final p in allPayments) {
    paymentsByOrder.putIfAbsent(p.orderId, () => []).add(p);
  }

  var pendingCount = 0;
  var pendingTotal = const Money.zero();
  for (final order in orders) {
    final financials = OrderFinancials.of(order, paymentsByOrder[order.id] ?? const []);
    if (financials.hasOutstandingBalance) {
      pendingCount++;
      pendingTotal = pendingTotal + financials.balance;
    }
  }

  final thisMonthsBookings = orders
      .where((o) => o.createdAt.year == now.year && o.createdAt.month == now.month)
      .length;

  // Intentional behaviour change #2 (Phase 2B brief): the advance is now a
  // real Payment row, so "This Month's Revenue" collapses to a single
  // basis — every payment dated this month. No separate advance-of-orders-
  // created-this-month term.
  final thisMonthsRevenue = allPayments
      .where((p) => p.date.year == now.year && p.date.month == now.month)
      .fold(const Money.zero(), (sum, p) => sum + p.amount);

  return DashboardStats(
    thisWeeksShootsCount: thisWeeksShoots,
    pendingPaymentsCount: pendingCount,
    pendingPaymentsTotal: pendingTotal,
    thisMonthsBookingsCount: thisMonthsBookings,
    thisMonthsRevenue: thisMonthsRevenue,
  );
}

/// Replaces `dashboardStatsProvider` (`lib/providers/dashboard_provider.dart`).
/// Computed entirely from [OrderFinancials] — the single canonical balance
/// formula (F2) — rather than `Order.balance`'s stale `totalAmount -
/// advanceAmount` shortcut. `AsyncValue` because both source streams are
/// now async; Home becomes an AsyncValue-driven widget (Step 3/4).
final dashboardStatsProvider = Provider<AsyncValue<DashboardStats>>((ref) {
  final ordersAsync = ref.watch(ordersProvider);
  final paymentsAsync = ref.watch(allPaymentsProvider);

  if (ordersAsync.hasError) {
    return AsyncValue.error(ordersAsync.error!, ordersAsync.stackTrace!);
  }
  if (paymentsAsync.hasError) {
    return AsyncValue.error(paymentsAsync.error!, paymentsAsync.stackTrace!);
  }
  final orders = ordersAsync.valueOrNull;
  final payments = paymentsAsync.valueOrNull;
  if (orders == null || payments == null) {
    return const AsyncValue.loading();
  }
  return AsyncValue.data(_computeStats(orders, payments));
});
