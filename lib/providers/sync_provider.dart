import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'category_provider.dart';
import 'customer_provider.dart';
import 'order_provider.dart';
import 'payment_provider.dart';

/// Pulls the logged-in owner's data from the backend into the local Hive
/// mirror. Called after login and on app start when a session exists. Each
/// provider's refresh swallows its own errors, so this never throws.
Future<void> syncAllData(WidgetRef ref) async {
  await Future.wait([
    ref.read(categoryProvider.notifier).refresh(),
    ref.read(customerProvider.notifier).refresh(),
    ref.read(orderProvider.notifier).refresh(),
    ref.read(paymentProvider.notifier).refresh(),
  ]);
}
