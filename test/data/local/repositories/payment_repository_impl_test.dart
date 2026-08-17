import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:shutterbook/data/local/app_database.dart';
import 'package:shutterbook/data/local/mappers/payment_mapper.dart';
import 'package:shutterbook/data/local/repositories/payment_repository_impl.dart';
import 'package:shutterbook/domain/models/money.dart';
import 'package:shutterbook/domain/models/payment.dart';

import '../test_database.dart';

void main() {
  late AppDatabase db;
  late PaymentRepositoryImpl repo;

  setUp(() {
    db = openTestDatabase();
    repo = PaymentRepositoryImpl(db);
  });

  tearDown(() => db.close());

  test('add() defaults to PaymentType.balance, matching every existing UI call site', () async {
    final payment = await repo.add(orderId: 'order-1', amount: const Money(1000));
    expect(payment.type, PaymentType.balance);
  });

  test('add() writes exactly one outbox entry, in the same transaction as the row', () async {
    final payment = await repo.add(orderId: 'order-1', amount: const Money(1000));

    final outboxRows = await db.outboxDao.readAll();
    final forThisPayment = outboxRows.where((r) => r.entityId == payment.id);
    expect(forThisPayment, hasLength(1));
    expect(forThisPayment.single.entityType, 'payment');
    expect(forThisPayment.single.operation, 'create');
  });

  test('add() atomicity: a forced row-insert failure leaves no outbox entry behind', () async {
    const forcedId = 'forced-payment-id';
    final atomicRepo = PaymentRepositoryImpl(db, newId: () => forcedId);

    // Pre-occupy the id the repo is about to try to insert, so its own
    // insert collides on the primary key and throws.
    final now = DateTime.now().toUtc();
    final colliding = Payment(
      id: forcedId,
      orderId: 'someone-elses-order',
      amount: const Money(1),
      date: now,
      type: PaymentType.balance,
      createdAt: now,
      updatedAt: now,
    );
    await db.paymentDao.insertRow(PaymentMapper.toInsertCompanion(colliding));

    await expectLater(
      atomicRepo.add(orderId: 'order-2', amount: const Money(999)),
      throwsA(anything),
    );

    final outboxRows = await db.outboxDao.readAll();
    expect(
      outboxRows.where((r) => r.entityId == forcedId && r.operation == 'create'),
      isEmpty,
      reason: 'the failed insert must not have left an outbox entry either',
    );
  });

  test('watchForOrder() is newest-first and excludes soft-deleted rows', () async {
    final older = await repo.add(
      orderId: 'order-1',
      amount: const Money(100),
      date: DateTime.utc(2026, 1, 1),
    );
    final newer = await repo.add(
      orderId: 'order-1',
      amount: const Money(200),
      date: DateTime.utc(2026, 6, 1),
    );
    final unrelated = await repo.add(orderId: 'order-OTHER', amount: const Money(300));

    final forOrder1 = await repo.watchForOrder('order-1').first;
    expect(forOrder1.map((p) => p.id), [newer.id, older.id]);
    expect(forOrder1.any((p) => p.id == unrelated.id), isFalse);

    await db.customUpdate(
      'UPDATE payments SET deleted_at = ? WHERE id = ?',
      variables: [
        Variable.withInt(DateTime.now().millisecondsSinceEpoch),
        Variable.withString(newer.id),
      ],
      updates: {db.payments},
    );

    final afterSoftDelete = await repo.watchForOrder('order-1').first;
    expect(afterSoftDelete.map((p) => p.id), [older.id]);
  });

  test('money round-trips through the database without losing precision', () async {
    const amounts = [1, 99, 100, 12345, 999999999];
    for (final paise in amounts) {
      final written = await repo.add(orderId: 'order-precision', amount: Money(paise));
      final readBack = (await repo.watchForOrder('order-precision').first)
          .firstWhere((p) => p.id == written.id);
      expect(readBack.amount.paise, paise);
    }
  });
}
