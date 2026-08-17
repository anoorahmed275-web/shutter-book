import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/customer.dart';
import 'database_providers.dart';

/// Replaces `ref.watch(customerProvider)` (`lib/providers/customer_provider.dart`).
/// Ordered by name — see `CustomerRepositoryImpl.watchAll`.
final customersProvider = StreamProvider<List<Customer>>((ref) {
  return ref.watch(customerRepositoryProvider).watchAll();
});

/// Replaces the invalid build()-time synchronous lookup at
/// `lib/screens/pipeline/pipeline_screen.dart:162`
/// (`ref.watch(customerProvider.notifier).byId(...)` inside `build()`).
final customersByIdProvider = StreamProvider<Map<String, Customer>>((ref) {
  return ref.watch(customerRepositoryProvider).watchAllById();
});

// Commands (create/update) go straight through `customerRepositoryProvider`
// — `ref.read(customerRepositoryProvider).create(...)` — no separate
// provider needed for a one-shot call.
