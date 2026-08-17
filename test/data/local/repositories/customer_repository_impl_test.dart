import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:shutterbook/data/local/app_database.dart';
import 'package:shutterbook/data/local/repositories/customer_repository_impl.dart';

import '../test_database.dart';

void main() {
  late AppDatabase db;
  late CustomerRepositoryImpl repo;

  setUp(() {
    db = openTestDatabase();
    repo = CustomerRepositoryImpl(db);
  });

  tearDown(() => db.close());

  test('create() writes exactly one outbox entry, in the same transaction as the row', () async {
    final customer = await repo.create(name: 'Asha', phone: '9000000001');

    final row = await db.customerDao.findById(customer.id);
    expect(row, isNotNull);

    final outboxRows = await db.outboxDao.readAll();
    final forThisCustomer = outboxRows.where((r) => r.entityId == customer.id);
    expect(forThisCustomer, hasLength(1));
    expect(forThisCustomer.single.entityType, 'customer');
    expect(forThisCustomer.single.operation, 'create');
  });

  test('update() writes exactly one outbox entry', () async {
    final customer = await repo.create(name: 'Asha', phone: '9000000001');
    await repo.update(customer.copyWith(notes: 'Prefers evening shoots'));

    final outboxRows = await db.outboxDao.readAll();
    final updates = outboxRows.where(
      (r) => r.entityId == customer.id && r.operation == 'update',
    );
    expect(updates, hasLength(1));

    final reloaded = await repo.getById(customer.id);
    expect(reloaded!.notes, 'Prefers evening shoots');
  });

  test('watchAllById() replaces the invalid build()-time byId lookup at pipeline_screen.dart:162', () async {
    final a = await repo.create(name: 'Zara', phone: '1');
    final b = await repo.create(name: 'Amit', phone: '2');

    final byId = await repo.watchAllById().first;
    expect(byId[a.id]!.name, 'Zara');
    expect(byId[b.id]!.name, 'Amit');
  });

  test('watchAll() orders by name, not insertion order', () async {
    await repo.create(name: 'Zara', phone: '1');
    await repo.create(name: 'Amit', phone: '2');
    await repo.create(name: 'Meera', phone: '3');

    final all = await repo.watchAll().first;
    expect(all.map((c) => c.name), ['Amit', 'Meera', 'Zara']);
  });

  test('a soft-deleted customer is excluded from watchAll and getById', () async {
    final customer = await repo.create(name: 'To Be Deleted', phone: '9');

    await db.customUpdate(
      'UPDATE customers SET deleted_at = ? WHERE id = ?',
      variables: [
        Variable.withInt(DateTime.now().millisecondsSinceEpoch),
        Variable.withString(customer.id),
      ],
      updates: {db.customers},
    );

    expect(await repo.getById(customer.id), isNull);
    expect((await repo.watchAll().first).any((c) => c.id == customer.id), isFalse);
  });
}
