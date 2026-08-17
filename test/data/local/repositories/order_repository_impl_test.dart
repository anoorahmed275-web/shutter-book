import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:shutterbook/data/local/app_database.dart';
import 'package:shutterbook/data/local/mappers/order_mapper.dart';
import 'package:shutterbook/data/local/mappers/payment_mapper.dart';
import 'package:shutterbook/data/local/repositories/order_repository_impl.dart';
import 'package:shutterbook/domain/models/money.dart';
import 'package:shutterbook/domain/models/order.dart';
import 'package:shutterbook/domain/models/payment.dart';
import 'package:shutterbook/domain/order_financials.dart';

import '../test_database.dart';

void main() {
  late AppDatabase db;
  late OrderRepositoryImpl repo;

  setUp(() {
    db = openTestDatabase();
    repo = OrderRepositoryImpl(db);
  });

  tearDown(() => db.close());

  group('create — advance persisted as a real Payment row (F6)', () {
    test('advance > 0 creates a Payment of type advance, not an Order field', () async {
      final order = await repo.create(
        customerId: 'cust-1',
        eventTypes: const ['Wedding'],
        eventDate: DateTime.utc(2026, 3, 1),
        totalAmount: const Money(500000),
        advanceAmount: const Money(200000),
      );

      final payments = await db.paymentDao.forOrder(order.id);
      expect(payments, hasLength(1));
      expect(payments.single.type, 'advance');
      expect(payments.single.amountPaise, 200000);
    });

    test('advance == 0 (the default) creates no Payment row at all', () async {
      final order = await repo.create(
        customerId: 'cust-1',
        eventTypes: const ['Wedding'],
        eventDate: DateTime.utc(2026, 3, 1),
        totalAmount: const Money(500000),
      );

      final payments = await db.paymentDao.forOrder(order.id);
      expect(payments, isEmpty);
    });
  });

  group('OrderFinancials.balance — the single canonical formula (F2)', () {
    /// Fetches the order's payments straight from the DB and maps them to
    /// domain [Payment]s, the same way Phase 2B's providers will.
    Future<OrderFinancials> financialsFor(Order order) async {
      final rows = await db.paymentDao.forOrder(order.id);
      return OrderFinancials.of(order, rows.map(PaymentMapper.toDomain).toList());
    }

    test('creation with advance only', () async {
      final order = await repo.create(
        customerId: 'cust-1',
        eventTypes: const ['Wedding'],
        eventDate: DateTime.utc(2026, 3, 1),
        totalAmount: const Money(500000), // ₹5,000
        advanceAmount: const Money(200000), // ₹2,000 advance
      );

      final financials = await financialsFor(order);
      expect(financials.paid.paise, 200000);
      expect(financials.balance.paise, 300000); // ₹3,000 still owed
      expect(financials.isPaidInFull, isFalse);
    });

    test('one partial payment on top of the advance', () async {
      final order = await repo.create(
        customerId: 'cust-1',
        eventTypes: const ['Wedding'],
        eventDate: DateTime.utc(2026, 3, 1),
        totalAmount: const Money(500000),
        advanceAmount: const Money(200000),
      );
      await db.paymentDao.insertRow(PaymentMapper.toInsertCompanion(
        _payment(orderId: order.id, paise: 100000),
      ));

      final financials = await financialsFor(order);
      expect(financials.paid.paise, 300000); // 2,000 advance + 1,000 partial
      expect(financials.balance.paise, 200000);
      expect(financials.isPaidInFull, isFalse);
    });

    test('full payment settles the balance to exactly zero', () async {
      final order = await repo.create(
        customerId: 'cust-1',
        eventTypes: const ['Wedding'],
        eventDate: DateTime.utc(2026, 3, 1),
        totalAmount: const Money(500000),
        advanceAmount: const Money(200000),
      );
      await db.paymentDao.insertRow(PaymentMapper.toInsertCompanion(
        _payment(orderId: order.id, paise: 300000),
      ));

      final financials = await financialsFor(order);
      expect(financials.balance.paise, 0);
      expect(financials.isPaidInFull, isTrue);
      expect(financials.isOverpaid, isFalse);
    });

    test('overpayment produces a negative balance, correctly flagged', () async {
      final order = await repo.create(
        customerId: 'cust-1',
        eventTypes: const ['Wedding'],
        eventDate: DateTime.utc(2026, 3, 1),
        totalAmount: const Money(500000),
        advanceAmount: const Money(200000),
      );
      await db.paymentDao.insertRow(PaymentMapper.toInsertCompanion(
        _payment(orderId: order.id, paise: 400000), // way more than owed
      ));

      final financials = await financialsFor(order);
      expect(financials.balance.paise, -100000);
      expect(financials.isPaidInFull, isTrue); // <= 0 counts as settled
      expect(financials.isOverpaid, isTrue);
    });
  });

  group('createWithNewCustomer — atomicity (fixes new_booking_form.dart:89-111)', () {
    test('forced order-insert failure rolls back the customer insert too', () async {
      const forcedCustomerId = 'forced-customer-id';
      const forcedOrderId = 'forced-order-id';
      final ids = <String>[forcedCustomerId, forcedOrderId];
      var i = 0;
      final atomicRepo = OrderRepositoryImpl(db, newId: () => ids[i++]);

      // Pre-occupy the order id the repo is about to try to use, so its
      // own insert collides on the primary key and throws.
      final now = DateTime.now().toUtc();
      final collidingOrder = Order(
        id: forcedOrderId,
        customerId: 'someone-else',
        eventTypes: const ['Other'],
        eventDate: now,
        totalAmount: const Money(1000),
        createdAt: now,
        updatedAt: now,
      );
      await db.orderDao.insertRow(OrderMapper.toInsertCompanion(collidingOrder));

      await expectLater(
        atomicRepo.createWithNewCustomer(
          customerName: 'New Customer',
          customerPhone: '9999999999',
          eventTypes: const ['Wedding'],
          eventDate: DateTime.utc(2026, 4, 1),
          totalAmount: const Money(100000),
        ),
        throwsA(anything),
      );

      // The customer insert happened earlier in the SAME transaction as
      // the failing order insert — it must have rolled back too.
      final customer = await db.customerDao.findById(forcedCustomerId);
      expect(customer, isNull, reason: 'customer insert must roll back with the order insert');

      // And no outbox entry for that customer should have survived either
      // — proving the entity write and its outbox entry share one
      // transaction, not just the two entity writes.
      final outboxRows = await db.outboxDao.readAll();
      expect(
        outboxRows.where((r) => r.entityId == forcedCustomerId),
        isEmpty,
        reason: 'outbox entry for the rolled-back customer must not survive either',
      );
    });

    test('success path writes customer + order + advance payment + 3 outbox entries atomically', () async {
      final result = await repo.createWithNewCustomer(
        customerName: 'Priya Rao',
        customerPhone: '9876543210',
        eventTypes: const ['Wedding', 'Reception'],
        eventDate: DateTime.utc(2026, 5, 10),
        totalAmount: const Money(800000),
        advanceAmount: const Money(300000),
      );

      final customerRow = await db.customerDao.findById(result.customer.id);
      final orderRow = await db.orderDao.findById(result.order.id);
      final payments = await db.paymentDao.forOrder(result.order.id);

      expect(customerRow, isNotNull);
      expect(orderRow, isNotNull);
      expect(payments, hasLength(1));
      expect(payments.single.type, 'advance');

      final outboxRows = await db.outboxDao.readAll();
      final entityIds = outboxRows.map((r) => r.entityId).toSet();
      expect(entityIds, containsAll([result.customer.id, result.order.id, payments.single.id]));
      expect(outboxRows, hasLength(3));
    });
  });

  group('outbox write per mutating method (transactional guarantee)', () {
    test('create() writes exactly one outbox entry for the order (no advance)', () async {
      final order = await repo.create(
        customerId: 'cust-1',
        eventTypes: const ['Birthday'],
        eventDate: DateTime.utc(2026, 6, 1),
        totalAmount: const Money(50000),
      );

      final outboxRows = await db.outboxDao.readAll();
      final forThisOrder = outboxRows.where((r) => r.entityId == order.id);
      expect(forThisOrder, hasLength(1));
      expect(forThisOrder.single.entityType, 'order');
      expect(forThisOrder.single.operation, 'create');
    });

    test('updateStatus() writes exactly one outbox entry', () async {
      final order = await repo.create(
        customerId: 'cust-1',
        eventTypes: const ['Birthday'],
        eventDate: DateTime.utc(2026, 6, 1),
        totalAmount: const Money(50000),
      );

      await repo.updateStatus(order.id, PipelineStatus.shootDone);

      final outboxRows = await db.outboxDao.readAll();
      final updates = outboxRows.where(
        (r) => r.entityId == order.id && r.operation == 'update',
      );
      expect(updates, hasLength(1));

      final updated = await repo.getById(order.id);
      expect(updated!.pipelineStatus, PipelineStatus.shootDone);
    });

    test('update() writes exactly one outbox entry', () async {
      final order = await repo.create(
        customerId: 'cust-1',
        eventTypes: const ['Birthday'],
        eventDate: DateTime.utc(2026, 6, 1),
        totalAmount: const Money(50000),
      );

      await repo.update(order.copyWith(venue: 'New Venue'));

      final outboxRows = await db.outboxDao.readAll();
      final updates = outboxRows.where(
        (r) => r.entityId == order.id && r.operation == 'update',
      );
      expect(updates, hasLength(1));

      final updated = await repo.getById(order.id);
      expect(updated!.venue, 'New Venue');
    });
  });

  group('soft delete exclusion', () {
    test('a row with deletedAt set is excluded from watchAll and getById', () async {
      final order = await repo.create(
        customerId: 'cust-1',
        eventTypes: const ['Corporate'],
        eventDate: DateTime.utc(2026, 7, 1),
        totalAmount: const Money(10000),
      );

      // Simulate a soft delete by writing deletedAt directly — no delete
      // path exists in the repository yet (out of scope for this phase).
      await db.customUpdate(
        'UPDATE orders SET deleted_at = ? WHERE id = ?',
        variables: [
          Variable.withInt(DateTime.now().millisecondsSinceEpoch),
          Variable.withString(order.id),
        ],
        updates: {db.orders},
      );

      expect(await repo.getById(order.id), isNull);
      expect(await repo.watchAll().first, isEmpty);
    });
  });

  group('deterministic ordering', () {
    test('watchAll() orders by eventDate, not insertion order', () async {
      final later = await repo.create(
        customerId: 'cust-1',
        eventTypes: const ['Other'],
        eventDate: DateTime.utc(2026, 12, 25),
        totalAmount: const Money(1000),
      );
      final earlier = await repo.create(
        customerId: 'cust-1',
        eventTypes: const ['Other'],
        eventDate: DateTime.utc(2026, 1, 1),
        totalAmount: const Money(1000),
      );

      final all = await repo.watchAll().first;
      expect(all.map((o) => o.id), [earlier.id, later.id]);
    });
  });
}

int _paymentSeq = 0;

Payment _payment({required String orderId, required int paise}) {
  final now = DateTime.now().toUtc();
  return Payment(
    id: 'test-payment-${_paymentSeq++}',
    orderId: orderId,
    amount: Money(paise),
    date: now,
    type: PaymentType.balance,
    createdAt: now,
    updatedAt: now,
  );
}
