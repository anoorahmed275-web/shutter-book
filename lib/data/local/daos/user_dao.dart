import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/users_table.dart';

part 'user_dao.g.dart';

@DriftAccessor(tables: [Users])
class UserDao extends DatabaseAccessor<AppDatabase> with _$UserDaoMixin {
  UserDao(super.db);

  Future<void> insertRow(UsersCompanion row) => into(users).insert(row);

  Future<void> updateRow(UsersCompanion row) =>
      (update(users)..where((t) => t.id.equals(row.id.value))).write(row);

  Future<UserRow?> findById(String id) => (select(users)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .getSingleOrNull();

  Stream<UserRow?> watchById(String id) => (select(users)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .watchSingleOrNull();

  /// Case-insensitive on email, matching `AuthRepository.findByEmail`'s
  /// existing `.toLowerCase()` comparison (`auth_provider.dart:44-50`).
  Future<UserRow?> findByEmail(String email) => (select(users)
        ..where((t) =>
            t.email.lower().equals(email.toLowerCase()) & t.deletedAt.isNull()))
      .getSingleOrNull();

  /// Case-insensitive on email, exact on phone — matches
  /// `AuthRepository.findByEmailOrPhone` (`auth_provider.dart:36-42`).
  Future<UserRow?> findByEmailOrPhone(String value) => (select(users)
        ..where((t) =>
            (t.email.lower().equals(value.toLowerCase()) |
                t.phone.equals(value)) &
            t.deletedAt.isNull()))
      .getSingleOrNull();
}
