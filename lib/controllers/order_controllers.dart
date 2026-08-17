import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/order.dart';
import 'database_providers.dart';

/// Replaces `ref.watch(orderProvider)` (`lib/providers/order_provider.dart`).
/// Ordered by event date — see `OrderRepositoryImpl.watchAll`.
final ordersProvider = StreamProvider<List<Order>>((ref) {
  return ref.watch(orderRepositoryProvider).watchAll();
});

/// Replaces the inline `orders.where((o) => o.customerId == customer.id)`
/// filter at `lib/screens/customers/customers_screen.dart:46-47`.
final ordersForCustomerProvider =
    StreamProvider.family<List<Order>, String>((ref, customerId) {
  return ref.watch(orderRepositoryProvider).watchForCustomer(customerId);
});

// Commands (create / createWithNewCustomer / updateStatus / update) go
// straight through `orderRepositoryProvider`.
