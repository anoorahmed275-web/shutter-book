import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../../domain/models/user.dart';
import '../../../domain/repositories/user_repository.dart';
import '../../sync/outbox_entry.dart';
import '../app_database.dart';
import '../mappers/user_mapper.dart';

class UserRepositoryImpl implements UserRepository {
  final AppDatabase _db;
  final String Function() _newId;

  UserRepositoryImpl(this._db, {String Function() newId = _defaultNewId})
      : _newId = newId;

  static String _defaultNewId() => const Uuid().v4();

  Map<String, dynamic> _payload(User u) => {
        'id': u.id,
        'ownerId': u.ownerId,
        'name': u.name,
        'email': u.email,
        'phone': u.phone,
        // Deliberately excludes passwordHash from the outbox snapshot —
        // even hashed, there's no reason to carry it through a sync
        // payload that a future backend won't need for this local-only
        // phase, and it keeps outbox payloads inspectable without leaking
        // credential material into logs/tooling that read them.
        'createdAt': u.createdAt.toUtc().toIso8601String(),
        'updatedAt': u.updatedAt.toUtc().toIso8601String(),
      };

  @override
  Future<User?> getById(String id) async {
    final row = await _db.userDao.findById(id);
    return row == null ? null : UserMapper.toDomain(row);
  }

  @override
  Stream<User?> watchById(String id) =>
      _db.userDao.watchById(id).map((row) => row == null ? null : UserMapper.toDomain(row));

  @override
  Future<User?> findByEmailOrPhone(String value) async {
    final row = await _db.userDao.findByEmailOrPhone(value.trim());
    return row == null ? null : UserMapper.toDomain(row);
  }

  @override
  Future<User?> findByEmail(String email) async {
    final row = await _db.userDao.findByEmail(email.trim());
    return row == null ? null : UserMapper.toDomain(row);
  }

  @override
  Future<User> register({
    required String name,
    required String email,
    required String phone,
    required String passwordHash,
    String? ownerId,
  }) async {
    final now = DateTime.now().toUtc();
    final user = User(
      id: _newId(),
      ownerId: ownerId,
      name: name,
      email: email,
      phone: phone,
      passwordHash: passwordHash,
      createdAt: now,
      updatedAt: now,
    );

    await _db.transaction(() async {
      await _db.userDao.insertRow(UserMapper.toInsertCompanion(user));
      await _db.outboxDao.insertEntry(
        entityType: 'user',
        entityId: user.id,
        operation: OutboxOperation.create,
        payload: jsonEncode(_payload(user)),
        createdAt: now,
      );
    });

    return user;
  }

  @override
  Future<void> resetPassword(String userId, String newPasswordHash) async {
    final existing = await _db.userDao.findById(userId);
    if (existing == null) {
      throw StateError('resetPassword: no user with id $userId');
    }
    final updated = UserMapper.toDomain(existing)
        .copyWith(passwordHash: newPasswordHash, updatedAt: DateTime.now().toUtc());
    await _writeUpdate(updated);
  }

  @override
  Future<void> updateProfile(
    String userId, {
    String? name,
    String? email,
    String? phone,
    String? newPasswordHash,
  }) async {
    final existing = await _db.userDao.findById(userId);
    if (existing == null) {
      throw StateError('updateProfile: no user with id $userId');
    }
    final updated = UserMapper.toDomain(existing).copyWith(
      name: name,
      email: email,
      phone: phone,
      passwordHash: newPasswordHash,
      updatedAt: DateTime.now().toUtc(),
    );
    await _writeUpdate(updated);
  }

  Future<void> _writeUpdate(User updated) async {
    await _db.transaction(() async {
      await _db.userDao.updateRow(UserMapper.toUpdateCompanion(updated));
      await _db.outboxDao.insertEntry(
        entityType: 'user',
        entityId: updated.id,
        operation: OutboxOperation.update,
        payload: jsonEncode(_payload(updated)),
        createdAt: updated.updatedAt,
      );
    });
  }
}
