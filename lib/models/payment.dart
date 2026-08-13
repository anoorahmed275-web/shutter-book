import 'package:hive/hive.dart';

part 'payment.g.dart';

@HiveType(typeId: 11)
enum PaymentType {
  @HiveField(0)
  advance,
  @HiveField(1)
  balance,
}

@HiveType(typeId: 3)
class Payment extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String orderId;

  @HiveField(2)
  double amount;

  @HiveField(3)
  DateTime date;

  @HiveField(4)
  PaymentType type;

  Payment({
    required this.id,
    required this.orderId,
    required this.amount,
    DateTime? date,
    required this.type,
  }) : date = date ?? DateTime.now();
}
