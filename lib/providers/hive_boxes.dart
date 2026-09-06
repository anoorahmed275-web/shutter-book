import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/user.dart';
import '../models/customer.dart';
import '../models/order.dart';
import '../models/payment.dart';
import '../models/category.dart';
import '../models/feedback_entry.dart';
import '../theme/app_colors.dart';

/// Box names as constants so the rest of the app never hardcodes strings.
class HiveBoxes {
  HiveBoxes._();

  static const String users = 'users_box';
  static const String customers = 'customers_box';
  static const String orders = 'orders_box';
  static const String payments = 'payments_box';
  static const String categories = 'categories_box';
  static const String feedback = 'feedback_box';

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
  Hive.registerAdapter(EventItemAdapter());
  Hive.registerAdapter(OrderAdapter());
  Hive.registerAdapter(PaymentTypeAdapter());
  Hive.registerAdapter(PaymentAdapter());
  Hive.registerAdapter(CategoryAdapter());
  Hive.registerAdapter(FeedbackEntryAdapter());

  await Future.wait([
    Hive.openBox<User>(HiveBoxes.users),
    Hive.openBox<Customer>(HiveBoxes.customers),
    Hive.openBox<Order>(HiveBoxes.orders),
    Hive.openBox<Payment>(HiveBoxes.payments),
    Hive.openBox<Category>(HiveBoxes.categories),
    Hive.openBox<FeedbackEntry>(HiveBoxes.feedback),
    Hive.openBox(HiveBoxes.settings),
  ]);

  await _seedCategoriesIfEmpty();
}

/// Clears every per-owner data box (used on logout) so a different account
/// signing in on the same device never sees the previous owner's cached data.
/// The settings box (theme, notifications) is intentionally preserved.
Future<void> clearDataBoxes() async {
  await Future.wait([
    Hive.box<User>(HiveBoxes.users).clear(),
    Hive.box<Customer>(HiveBoxes.customers).clear(),
    Hive.box<Order>(HiveBoxes.orders).clear(),
    Hive.box<Payment>(HiveBoxes.payments).clear(),
    Hive.box<Category>(HiveBoxes.categories).clear(),
    Hive.box<FeedbackEntry>(HiveBoxes.feedback).clear(),
  ]);
}

/// First-run seed: populates the category store from the default palette so the
/// app has sensible event types out of the box. Never overwrites existing data.
Future<void> _seedCategoriesIfEmpty() async {
  final box = Hive.box<Category>(HiveBoxes.categories);
  if (box.isNotEmpty) return;
  const uuid = Uuid();
  for (final entry in AppColors.defaultCategoryColors.entries) {
    final category = Category(
      id: uuid.v4(),
      name: entry.key,
      colorValue: entry.value.toARGB32(),
    );
    await box.put(category.id, category);
  }
}

