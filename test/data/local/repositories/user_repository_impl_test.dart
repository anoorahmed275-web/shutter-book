import 'package:flutter_test/flutter_test.dart';
import 'package:shutterbook/data/local/app_database.dart';
import 'package:shutterbook/data/local/repositories/user_repository_impl.dart';

import '../test_database.dart';

void main() {
  late AppDatabase db;
  late UserRepositoryImpl repo;

  setUp(() {
    db = openTestDatabase();
    repo = UserRepositoryImpl(db);
  });

  tearDown(() => db.close());

  test('register() writes exactly one outbox entry', () async {
    final user = await repo.register(
      name: 'Owner',
      email: 'Owner@Example.com',
      phone: '9000000000',
      passwordHash: 'hash-1',
    );

    final outboxRows = await db.outboxDao.readAll();
    final forThisUser = outboxRows.where((r) => r.entityId == user.id);
    expect(forThisUser, hasLength(1));
    expect(forThisUser.single.entityType, 'user');
    expect(forThisUser.single.operation, 'create');
  });

  test('findByEmail() is case-insensitive, matching AuthRepository.findByEmail', () async {
    await repo.register(
      name: 'Owner',
      email: 'Owner@Example.com',
      phone: '9000000000',
      passwordHash: 'hash-1',
    );

    expect(await repo.findByEmail('owner@example.com'), isNotNull);
    expect(await repo.findByEmail('OWNER@EXAMPLE.COM'), isNotNull);
  });

  test('findByEmailOrPhone() matches either identifier', () async {
    final user = await repo.register(
      name: 'Owner',
      email: 'owner@example.com',
      phone: '9000000000',
      passwordHash: 'hash-1',
    );

    expect((await repo.findByEmailOrPhone('owner@example.com'))!.id, user.id);
    expect((await repo.findByEmailOrPhone('9000000000'))!.id, user.id);
    expect(await repo.findByEmailOrPhone('nobody@example.com'), isNull);
  });

  test('resetPassword() writes exactly one outbox entry and updates the hash', () async {
    final user = await repo.register(
      name: 'Owner',
      email: 'owner@example.com',
      phone: '9000000000',
      passwordHash: 'old-hash',
    );

    await repo.resetPassword(user.id, 'new-hash');

    final updated = await repo.getById(user.id);
    expect(updated!.passwordHash, 'new-hash');

    final outboxRows = await db.outboxDao.readAll();
    final updates = outboxRows.where(
      (r) => r.entityId == user.id && r.operation == 'update',
    );
    expect(updates, hasLength(1));
  });

  test('updateProfile() only changes the fields that were passed', () async {
    final user = await repo.register(
      name: 'Owner',
      email: 'owner@example.com',
      phone: '9000000000',
      passwordHash: 'hash-1',
    );

    await repo.updateProfile(user.id, name: 'New Name');

    final updated = await repo.getById(user.id);
    expect(updated!.name, 'New Name');
    expect(updated.email, 'owner@example.com'); // unchanged
    expect(updated.passwordHash, 'hash-1'); // unchanged

    final outboxRows = await db.outboxDao.readAll();
    final updates = outboxRows.where(
      (r) => r.entityId == user.id && r.operation == 'update',
    );
    expect(updates, hasLength(1));
  });
}
