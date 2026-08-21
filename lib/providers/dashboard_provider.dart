import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/order.dart';
import 'order_provider.dart';
import 'payment_provider.dart';

class DashboardStats {
  final int todaysOrdersCount;
  final int thisWeeksShootsCount;
  final int pendingPaymentsCount;
  final double pendingPaymentsTotal;
  final int thisMonthsBookingsCount;
  final double thisMonthsRevenue;

  const DashboardStats({
    required this.todaysOrdersCount,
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

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Recomputes fresh every time it's watched/read, per spec ("compute and
/// display live counts from Hive data each time the screen loads").
final dashboardStatsProvider = Provider<DashboardStats>((ref) {
  final orders = ref.watch(orderProvider);
  final payments = ref.watch(paymentProvider);

  final now = DateTime.now();
  final weekStart = _startOfWeek(now);
  final weekEnd = weekStart.add(const Duration(days: 7));

  final todaysOrders = orders.where((o) => _sameDay(o.eventDate, now)).length;

  final thisWeeksShoots = orders.where((o) {
    return !o.eventDate.isBefore(weekStart) && o.eventDate.isBefore(weekEnd);
  }).length;

  final pendingOrders =
      orders.where((o) => o.totalAmount - o.advanceAmount > 0).toList();
  final pendingTotal =
      pendingOrders.fold(0.0, (sum, o) => sum + o.balance);

  final thisMonthsBookings = orders.where((o) {
    return o.createdAt.year == now.year && o.createdAt.month == now.month;
  }).length;

  final advanceThisMonth = orders
      .where((o) =>
          o.createdAt.year == now.year && o.createdAt.month == now.month)
      .fold(0.0, (sum, o) => sum + o.advanceAmount);

  final paymentsThisMonth = payments
      .where((p) => p.date.year == now.year && p.date.month == now.month)
      .fold(0.0, (sum, p) => sum + p.amount);

  return DashboardStats(
    todaysOrdersCount: todaysOrders,
    thisWeeksShootsCount: thisWeeksShoots,
    pendingPaymentsCount: pendingOrders.length,
    pendingPaymentsTotal: pendingTotal,
    thisMonthsBookingsCount: thisMonthsBookings,
    thisMonthsRevenue: advanceThisMonth + paymentsThisMonth,
  );
});

/// Convenience: orders whose balance > 0, used by the Home -> Customers
/// tap-through filter.
final pendingOrdersProvider = Provider<List<Order>>((ref) {
  final orders = ref.watch(orderProvider);
  return orders.where((o) => o.balance > 0).toList();
});
