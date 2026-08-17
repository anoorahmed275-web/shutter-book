import 'package:drift/drift.dart';

import '../../../domain/models/user.dart';
import '../app_database.dart';

/// The only place `UserRow` (drift) <-> `User` (domain) translation
/// happens.
class UserMapper {
  const UserMapper._();

  static User toDomain(UserRow row) => User(
        id: row.id,
        ownerId: row.ownerId,
        name: row.name,
        email: row.email,
        phone: row.phone,
        passwordHash: row.passwordHash,
        createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAt, isUtc: true),
      );

  static UsersCompanion toInsertCompanion(User user) => UsersCompanion.insert(
        id: user.id,
        ownerId: Value(user.ownerId),
        name: user.name,
        email: user.email,
        phone: user.phone,
        passwordHash: user.passwordHash,
        createdAt: user.createdAt.toUtc().millisecondsSinceEpoch,
        updatedAt: user.updatedAt.toUtc().millisecondsSinceEpoch,
      );

  static UsersCompanion toUpdateCompanion(User user) => UsersCompanion(
        id: Value(user.id),
        ownerId: Value(user.ownerId),
        name: Value(user.name),
        email: Value(user.email),
        phone: Value(user.phone),
        passwordHash: Value(user.passwordHash),
        updatedAt: Value(user.updatedAt.toUtc().millisecondsSinceEpoch),
      );
}
