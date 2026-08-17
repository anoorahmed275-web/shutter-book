import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/app_database.dart';
import '../data/local/repositories/customer_repository_impl.dart';
import '../data/local/repositories/order_repository_impl.dart';
import '../data/local/repositories/payment_repository_impl.dart';
import '../data/local/repositories/user_repository_impl.dart';
import '../domain/repositories/customer_repository.dart';
import '../domain/repositories/order_repository.dart';
import '../domain/repositories/payment_repository.dart';
import '../domain/repositories/user_repository.dart';

/// The single, app-scoped SQLite database instance. `main()` opens it once
/// (via `AppDatabase.defaults()`) and overrides this provider with that
/// instance before `runApp` — see `lib/main.dart`. Nothing in this file
/// constructs the real on-device database itself, so tests can override
/// this with an in-memory `AppDatabase` just as easily.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError(
    'appDatabaseProvider must be overridden in main() with an already-open AppDatabase.',
  );
});

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  return CustomerRepositoryImpl(ref.watch(appDatabaseProvider));
});

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return OrderRepositoryImpl(ref.watch(appDatabaseProvider));
});

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return PaymentRepositoryImpl(ref.watch(appDatabaseProvider));
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepositoryImpl(ref.watch(appDatabaseProvider));
});
