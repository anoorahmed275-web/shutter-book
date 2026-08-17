import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../../domain/models/money.dart';
import '../../../domain/models/payment.dart';
import '../../../domain/repositories/payment_repository.dart';
import '../../sync/outbox_entry.dart';
import '../app_database.dart';
import '../mappers/payment_mapper.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  final AppDatabase _db;
  final String Function() _newId;

  PaymentRepositoryImpl(this._db, {String Function() newId = _defaultNewId})
      : _newId = newId;

  static String _defaultNewId() => const Uuid().v4();

  static Map<String, dynamic> payload(Payment p) => {
        'id': p.id,
        'ownerId': p.ownerId,
        'orderId': p.orderId,
        'amountPaise': p.amount.paise,
        'date': p.date.toUtc().toIso8601String(),
        'type': p.type.storageValue,
        'createdAt': p.createdAt.toUtc().toIso8601String(),
        'updatedAt': p.updatedAt.toUtc().toIso8601String(),
      };

  @override
  Stream<List<Payment>> watchForOrder(String orderId) => _db.paymentDao
      .watchForOrder(orderId)
      .map((rows) => rows.map(PaymentMapper.toDomain).toList());

  @override
  Stream<List<Payment>> watchAll() =>
      _db.paymentDao.watchAll().map((rows) => rows.map(PaymentMapper.toDomain).toList());

  @override
  Future<Payment> add({
    required String orderId,
    required Money amount,
    PaymentType type = PaymentType.balance,
    DateTime? date,
    String? ownerId,
  }) async {
    final now = DateTime.now().toUtc();
    final payment = Payment(
      id: _newId(),
      ownerId: ownerId,
      orderId: orderId,
      amount: amount,
      date: (date ?? now).toUtc(),
      type: type,
      createdAt: now,
      updatedAt: now,
    );

    await _db.transaction(() async {
      await _db.paymentDao.insertRow(PaymentMapper.toInsertCompanion(payment));
      await _db.outboxDao.insertEntry(
        entityType: 'payment',
        entityId: payment.id,
        operation: OutboxOperation.create,
        payload: jsonEncode(payload(payment)),
        createdAt: now,
      );
    });

    return payment;
  }
}
