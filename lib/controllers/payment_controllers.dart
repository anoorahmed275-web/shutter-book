import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/payment.dart';
import 'database_providers.dart';

/// Replaces the invalid build()-time synchronous lookup at
/// `lib/screens/customers/customers_screen.dart:166`
/// (`ref.watch(paymentProvider.notifier).forOrder(...)` inside `build()`).
/// Newest-first — see `PaymentRepositoryImpl.watchForOrder`.
final paymentsForOrderProvider =
    StreamProvider.family<List<Payment>, String>((ref, orderId) {
  return ref.watch(paymentRepositoryProvider).watchForOrder(orderId);
});

/// Every payment across every order. Feeds anything that must reconcile
/// against payments app-wide rather than one order at a time: the
/// dashboard's Pending Payments / This Month's Revenue
/// (`lib/controllers/dashboard_controller.dart`) and the Customers
/// screen's `onlyWithBalance` filter and collapsed-row balance badge
/// (replaces `customers_screen.dart:36-38`/`:48-49`'s old `Order.balance`
/// shortcut with the real per-order [OrderFinancials]).
final allPaymentsProvider = StreamProvider<List<Payment>>((ref) {
  return ref.watch(paymentRepositoryProvider).watchAll();
});

// Commands (add) go straight through `paymentRepositoryProvider`.
