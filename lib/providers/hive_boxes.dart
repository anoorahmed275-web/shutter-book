import 'package:hive_flutter/hive_flutter.dart';
import '../models/user.dart';
import '../models/customer.dart';
import '../models/order.dart';
import '../models/payment.dart';

/// Box names as constants so the rest of the app never hardcodes strings.
class HiveBoxes {
  HiveBoxes._();

  static const String users = 'users_box';
  static const String customers = 'customers_box';
  static const String orders = 'orders_box';
  static const String payments = 'payments_box';

  /// Small settings box: session (active user id), theme mode, locale.
  static const String settings = 'settings_box';
}

/// Call once in main() before runApp(). Registers every adapter and opens
/// every box the app needs.
Future<void> initHive() async {
  await Hive.initFlutter();

  Hive.registerAdapter(UserAdapter());
  Hive.registerAdapter(CustomerAdapter());
  Hive.registerAdapter(PipelineStatusAdapter());
  Hive.registerAdapter(OrderAdapter());
  Hive.registerAdapter(PaymentTypeAdapter());
  Hive.registerAdapter(PaymentAdapter());

  await Future.wait([
    Hive.openBox<User>(HiveBoxes.users),
    Hive.openBox<Customer>(HiveBoxes.customers),
    Hive.openBox<Order>(HiveBoxes.orders),
    Hive.openBox<Payment>(HiveBoxes.payments),
    Hive.openBox(HiveBoxes.settings),
  ]);
}
