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

  /// How the money was received — 'Cash' or 'UPI'. Mirrors the HTML method.
  @HiveField(5)
  String method;

  /// Optional free-text note about this payment.
  @HiveField(6)
  String? note;

  Payment({
    required this.id,
    required this.orderId,
    required this.amount,
    DateTime? date,
    required this.type,
    this.method = 'Cash',
    this.note,
  }) : date = date ?? DateTime.now();

  factory Payment.fromJson(Map<String, dynamic> json) => Payment(
        id: json['id'] as String,
        orderId: json['orderId'] as String,
        // DRF renders DecimalField as a string ("6000.00").
        amount: double.parse(json['amount'].toString()),
        date: json['date'] != null
            ? DateTime.parse(json['date'] as String)
            : null,
        type: PaymentType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => PaymentType.advance,
        ),
        method: (json['method'] as String?) ?? 'Cash',
        note: json['note'] as String?,
      );

  /// Payload for POST /payments/.
  Map<String, dynamic> toJson() => {
        'id': id,
        'orderId': orderId,
        'amount': amount,
        'date': date.toUtc().toIso8601String(),
        'type': type.name,
        'method': method,
        'note': note,
      };
}
