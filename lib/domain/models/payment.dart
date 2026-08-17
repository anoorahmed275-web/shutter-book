import 'money.dart';

/// Mirrors `lib/models/payment.dart`'s `PaymentType` enum exactly.
enum PaymentType {
  advance,
  balance;

  /// snake_case wire/storage value — persisted as TEXT, never as an index.
  String get storageValue => switch (this) {
        PaymentType.advance => 'advance',
        PaymentType.balance => 'balance',
      };

  static PaymentType fromStorageValue(String value) => switch (value) {
        'advance' => PaymentType.advance,
        'balance' => PaymentType.balance,
        _ => throw ArgumentError('Unknown PaymentType storage value: $value'),
      };
}

/// Pure domain entity — no persistence annotations. Mirrors
/// `lib/models/payment.dart`.
class Payment {
  final String id;
  final String? ownerId;
  final String orderId;
  final Money amount;
  final DateTime date;
  final PaymentType type;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Payment({
    required this.id,
    this.ownerId,
    required this.orderId,
    required this.amount,
    required this.date,
    required this.type,
    required this.createdAt,
    required this.updatedAt,
  });
}
