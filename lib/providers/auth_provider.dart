import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/user.dart';
import '../utils/validators.dart';
import 'hive_boxes.dart';
import 'settings_provider.dart';

Box<User> get _box => Hive.box<User>(HiveBoxes.users);

// --- Password hashing -------------------------------------------------------
// Stored as "pbkdf2$<iterations>$<salt b64>$<hash b64>" (PBKDF2-HMAC-SHA256).
// Older builds stored a bare unsalted SHA-256 hex digest; those still verify
// and are upgraded to the salted form on the next successful login.

const _pbkdf2Iterations = 20000;

Uint8List _pbkdf2(List<int> password, List<int> salt, int iterations) {
  final hmac = Hmac(sha256, password);
  // Single block (32 bytes) is all we need: U1 = HMAC(salt || INT(1)).
  var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
  final out = Uint8List.fromList(u);
  for (var i = 1; i < iterations; i++) {
    u = hmac.convert(u).bytes;
    for (var j = 0; j < out.length; j++) {
      out[j] ^= u[j];
    }
  }
  return out;
}

/// Hashes [raw] with a fresh random salt.
String hashPassword(String raw) {
  final rnd = Random.secure();
  final salt = List<int>.generate(16, (_) => rnd.nextInt(256));
  final hash = _pbkdf2(utf8.encode(raw), salt, _pbkdf2Iterations);
  return 'pbkdf2\$$_pbkdf2Iterations\$${base64.encode(salt)}\$${base64.encode(hash)}';
}

bool _isLegacyHash(String stored) => !stored.startsWith('pbkdf2\$');

/// Checks [raw] against a stored hash (salted or legacy).
bool verifyPassword(String raw, String stored) {
  if (stored.isEmpty) return false;
  if (_isLegacyHash(stored)) {
    return sha256.convert(utf8.encode(raw)).toString() == stored;
  }
  final parts = stored.split('\$');
  if (parts.length != 4) return false;
  final iterations = int.tryParse(parts[1]) ?? 0;
  if (iterations <= 0) return false;
  final salt = base64.decode(parts[2]);
  final expected = base64.decode(parts[3]);
  final actual = _pbkdf2(utf8.encode(raw), salt, iterations);
  if (actual.length != expected.length) return false;
  var diff = 0;
  for (var i = 0; i < actual.length; i++) {
    diff |= actual[i] ^ expected[i];
  }
  return diff == 0;
}

/// Raised by [AuthRepository] with a user-presentable message.
class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// On-device auth. Accounts live in the Hive users box with a salted password
/// hash; the active session is the user id held by [sessionProvider].
class AuthRepository {
  AuthRepository(this._ref);

  final Ref _ref;

  User? _findByEmail(String email) {
    final v = email.trim().toLowerCase();
    if (v.isEmpty) return null;
    for (final u in _box.values) {
      if (u.email.trim().toLowerCase() == v) return u;
    }
    return null;
  }

  User? _findByPhone(String phone) {
    if (phone.trim().isEmpty) return null;
    for (final u in _box.values) {
      if (Validators.samePhone(u.phone, phone)) return u;
    }
    return null;
  }

  void _check(String? error) {
    if (error != null) throw AuthException(error);
  }

  /// Validates the details and saves the new account to the device.
  Future<User> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    String? businessName,
    String? address,
    String? logoPath,
  }) async {
    _check(Validators.email(email));
    _check(Validators.phone(phone));
    _check(Validators.password(password));
    if (_findByEmail(email) != null) {
      throw AuthException('An account with this email already exists');
    }
    if (_findByPhone(phone) != null) {
      throw AuthException('An account with this phone already exists');
    }
    final user = User(
      id: const Uuid().v4(),
      name: name,
      email: email.trim(),
      phone: phone.trim(),
      passwordHash: hashPassword(password),
      businessName: businessName,
      address: address,
      logoPath: logoPath,
    );
    await _box.put(user.id, user);
    return user;
  }

  /// Logs in by email OR phone against the accounts stored on this device.
  Future<User> login(String identifier, String password) async {
    final id = identifier.trim();
    final user = _findByEmail(id) ?? (id.contains('@') ? null : _findByPhone(id));
    if (user == null || !verifyPassword(password, user.passwordHash)) {
      throw AuthException('Invalid credentials');
    }
    if (_isLegacyHash(user.passwordHash)) {
      user.passwordHash = hashPassword(password);
      await user.save();
    }
    return user;
  }

  /// Starts a password reset: the email must belong to an account on this
  /// device.
  Future<void> forgotPassword(String email) async {
    _check(Validators.email(email));
    if (_findByEmail(email) == null) {
      throw AuthException('No account found with this email');
    }
  }

  /// Sets a new password for the account with [email].
  Future<void> resetPassword(String email, String newPassword) async {
    _check(Validators.password(newPassword));
    final user = _findByEmail(email);
    if (user == null) {
      throw AuthException('No account found with this email');
    }
    user.passwordHash = hashPassword(newPassword);
    await user.save();
  }

  /// Updates the current owner's studio profile.
  /// Sets (or with null, removes) the studio logo image path.
  Future<void> setLogo(String? path) async {
    final userId = _ref.read(sessionProvider);
    final user = userId == null ? null : _box.get(userId);
    if (user == null) throw AuthException('Please log in again');
    user.logoPath = path;
    await user.save();
    _ref.invalidate(currentUserProvider);
    _ref.read(profileRevisionProvider.notifier).state++;
  }

  Future<User> updateProfile({
    String? name,
    String? email,
    String? phone,
    String? businessName,
    String? address,
    String? newPassword,
  }) async {
    final userId = _ref.read(sessionProvider);
    final user = userId == null ? null : _box.get(userId);
    if (user == null) throw AuthException('Please log in again');

    if (email != null) {
      _check(Validators.email(email));
      final other = _findByEmail(email);
      if (other != null && other.id != user.id) {
        throw AuthException('An account with this email already exists');
      }
    }
    if (phone != null) {
      _check(Validators.phone(phone));
      final other = _findByPhone(phone);
      if (other != null && other.id != user.id) {
        throw AuthException('An account with this phone already exists');
      }
    }
    if (newPassword != null && newPassword.isNotEmpty) {
      _check(Validators.password(newPassword));
    }

    if (name != null) user.name = name;
    if (email != null) user.email = email.trim();
    if (phone != null) user.phone = phone.trim();
    if (businessName != null) user.businessName = businessName;
    if (address != null) user.address = address;
    if (newPassword != null && newPassword.isNotEmpty) {
      user.passwordHash = hashPassword(newPassword);
    }
    await user.save();
    _ref.invalidate(currentUserProvider);
    _ref.read(profileRevisionProvider.notifier).state++;
    return user;
  }
}

final authRepositoryProvider =
    Provider<AuthRepository>((ref) => AuthRepository(ref));

/// Bumped whenever the logged-in user's profile is saved. The User is a
/// HiveObject edited in place, so [currentUserProvider] hands back the same
/// instance and Riverpod would not rebuild its watchers; watching this too
/// makes the header pick up a new studio name / logo right away.
final profileRevisionProvider = StateProvider<int>((ref) => 0);

/// Resolves the currently logged-in User from the users box using the
/// session's stored id. Stays synchronous so the header/profile read it cheaply.
final currentUserProvider = Provider<User?>((ref) {
  final userId = ref.watch(sessionProvider);
  if (userId == null) return null;
  return _box.get(userId);
});
