import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/user.dart';
import '../domain/repositories/user_repository.dart';
import 'database_providers.dart';
import 'settings_controllers.dart';

/// Relocated from the old `lib/providers/auth_provider.dart:12` (deleted in
/// Step 4) — unchanged. Hashing stays outside the repository by design;
/// see the Phase 2A summary for why.
String hashPassword(String raw) => sha256.convert(utf8.encode(raw)).toString();

/// Relocated from `lib/providers/auth_provider.dart:16`, unchanged. The
/// prototype's "forgot password" flow accepts this fixed code — no real
/// email is sent. Not a Phase 2B concern; carried over as-is.
const String kPrototypeOtp = '123456';

/// Composes `UserRepository.findByEmailOrPhone` + a caller-side hash
/// comparison — Phase 2A deliberately did not make this a repository
/// method (hashing isn't a persistence concern). Matches
/// `AuthRepository.login`'s old semantics exactly
/// (`lib/providers/auth_provider.dart:52-57`).
class AuthController {
  AuthController(this._userRepository);
  final UserRepository _userRepository;

  Future<User?> login(String identifier, String rawPassword) async {
    final user = await _userRepository.findByEmailOrPhone(identifier.trim());
    if (user == null) return null;
    if (user.passwordHash != hashPassword(rawPassword)) return null;
    return user;
  }
}

final authControllerProvider = Provider<AuthController>((ref) {
  return AuthController(ref.watch(userRepositoryProvider));
});

/// Replaces `currentUserProvider` (`lib/providers/auth_provider.dart:80-84`).
/// Was a synchronous `Provider<User?>` reading straight off a Hive box;
/// now genuinely async, so every consumer (Profile) becomes an
/// AsyncValue-driven widget — see Step 3/4.
final currentUserProvider = StreamProvider<User?>((ref) {
  final userId = ref.watch(sessionProvider);
  if (userId == null) return Stream.value(null);
  return ref.watch(userRepositoryProvider).watchById(userId);
});
