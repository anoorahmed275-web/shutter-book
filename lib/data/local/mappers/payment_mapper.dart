import 'package:drift/drift.dart';

import '../../../domain/models/money.dart';
import '../../../domain/models/payment.dart';
import '../app_database.dart';

/// The only place `PaymentRow` (drift) <-> `Payment` (domain) translation
/// happens.
class PaymentMapper {
  const PaymentMapper._();

  static Payment toDomain(PaymentRow row) => Payment(
        id: row.id,
        ownerId: row.ownerId,
        orderId: row.orderId,
        amount: Money(row.amountPaise),
        date: DateTime.fromMillisecondsSinceEpoch(row.date, isUtc: true),
        type: PaymentType.fromStorageValue(row.type),
        createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAt, isUtc: true),
      );

  static PaymentsCompanion toInsertCompanion(Payment payment) =>
      PaymentsCompanion.insert(
        id: payment.id,
        ownerId: Value(payment.ownerId),
        orderId: payment.orderId,
        amountPaise: payment.amount.paise,
        date: payment.date.toUtc().millisecondsSinceEpoch,
        type: payment.type.storageValue,
        createdAt: payment.createdAt.toUtc().millisecondsSinceEpoch,
        updatedAt: payment.updatedAt.toUtc().millisecondsSinceEpoch,
      );
}
