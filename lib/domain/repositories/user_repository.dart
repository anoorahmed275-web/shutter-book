import '../models/user.dart';

/// Abstract contract only — no implementation here. See
/// `lib/data/local/repositories/user_repository_impl.dart`.
///
/// Method surface is derived from `lib/providers/auth_provider.dart`'s
/// `AuthRepository` (`register`, `findByEmailOrPhone`, `findByEmail`,
/// `login`, `resetPassword`, `updateProfile`) and `currentUserProvider`.
///
/// Deliberately excludes `login(identifier, rawPassword)` and password
/// hashing — see the Phase 2A summary for why that responsibility stays
/// outside the repository (it isn't a persistence concern, and the old
/// code already kept `hashPassword()` as a standalone function rather than
/// a method on `AuthRepository`).
abstract class UserRepository {
  Future<User?> getById(String id);

  /// Stream-based id lookup — a future replacement for `currentUserProvider`
  /// (`lib/providers/auth_provider.dart:80-84`), which today derives
  /// synchronously from `sessionProvider` + a raw `Box.get`.
  Stream<User?> watchById(String id);

  /// Case-insensitive on email, exact match on phone — matches
  /// `AuthRepository.findByEmailOrPhone`'s existing semantics
  /// (`lib/providers/auth_provider.dart:36-42`).
  Future<User?> findByEmailOrPhone(String value);

  /// Case-insensitive on email — matches
  /// `AuthRepository.findByEmail`'s existing semantics
  /// (`lib/providers/auth_provider.dart:44-50`).
  Future<User?> findByEmail(String email);

  /// [passwordHash] must already be hashed by the caller (see class doc).
  /// Matches `AuthRepository.register(...)`'s semantics.
  Future<User> register({
    required String name,
    required String email,
    required String phone,
    required String passwordHash,
    String? ownerId,
  });

  /// [newPasswordHash] must already be hashed by the caller. Matches
  /// `AuthRepository.resetPassword(...)`'s semantics.
  Future<void> resetPassword(String userId, String newPasswordHash);

  /// [newPasswordHash] must already be hashed by the caller if provided.
  /// Matches `AuthRepository.updateProfile(...)`'s semantics — only
  /// non-null fields are changed.
  Future<void> updateProfile(
    String userId, {
    String? name,
    String? email,
    String? phone,
    String? newPasswordHash,
  });
}
