import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/user.dart';
import '../services/email_service.dart';
import '../services/otp_service.dart';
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

/// Code lengths per flow (kept as the screens already show them).
const int kRegisterOtpLength = 4;
const int kEmailChangeOtpLength = 4;
const int kPasswordChangeOtpLength = 4;
const int kResetOtpLength = 6;

/// Raised by [AuthRepository] with a user-presentable message.
class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Sends and checks the emailed one-time codes. Overridden in tests.
final otpServiceProvider = Provider<OtpService>((ref) => OtpService());

/// On-device auth. Accounts live in the Hive users box with a salted password
/// hash; the active session is the user id held by [sessionProvider].
class AuthRepository {
  AuthRepository(this._ref);

  final Ref _ref;

  OtpService get _otp => _ref.read(otpServiceProvider);

  /// Registrations awaiting OTP verification, keyed by lower-cased email.
  /// The account is only stored once the code is verified.
  final Map<String, User> _pending = {};

  /// Emails whose reset code was verified, with when that permission expires.
  final Map<String, DateTime> _resetVerified = {};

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

  Future<void> _sendOtp(String email, String purpose, int length) async {
    try {
      await _otp.send(email: email, purpose: purpose, length: length);
    } on EmailException catch (e) {
      throw AuthException(e.message);
    }
  }

  /// Validates the details, holds the account, and emails a code.
  /// The account is saved once [verifyOtp] confirms the code.
  Future<User> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    String? businessName,
    String? address,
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
    );
    await _sendOtp(email, 'register', kRegisterOtpLength);
    _pending[email.trim().toLowerCase()] = user;
    return user;
  }

  /// Emails a code to confirm a change of the owner's email to [newEmail].
  Future<void> sendEmailChangeOtp(String newEmail) async {
    _check(Validators.email(newEmail));
    final me = _ref.read(currentUserProvider);
    final other = _findByEmail(newEmail);
    if (other != null && other.id != me?.id) {
      throw AuthException('An account with this email already exists');
    }
    await _sendOtp(newEmail, 'email_change', kEmailChangeOtpLength);
  }

  /// Emails a code to the owner's current address to confirm a new password.
  Future<String> sendPasswordChangeOtp() async {
    final me = _ref.read(currentUserProvider);
    if (me == null) throw AuthException('Please log in again');
    await _sendOtp(me.email, 'password_change', kPasswordChangeOtpLength);
    return me.email;
  }

  /// Verifies an emailed code for [purpose]
  /// (`register` | `reset` | `email_change` | `password_change`).
  /// A verified registration is saved to the device.
  Future<void> verifyOtp(String email, String code, String purpose) async {
    if (!_otp.verify(email: email, purpose: purpose, code: code)) {
      throw AuthException('Invalid or expired code');
    }
    final key = email.trim().toLowerCase();
    if (purpose == 'register') {
      final user = _pending.remove(key);
      if (user == null) {
        throw AuthException('Registration expired. Please register again.');
      }
      await _box.put(user.id, user);
    } else if (purpose == 'reset') {
      _resetVerified[key] = DateTime.now().add(OtpService.validity);
    }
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
  /// device; a 6-digit code is emailed to it.
  Future<void> forgotPassword(String email) async {
    _check(Validators.email(email));
    if (_findByEmail(email) == null) {
      throw AuthException('No account found with this email');
    }
    await _sendOtp(email, 'reset', kResetOtpLength);
  }

  /// Sets a new password once the reset code for [email] has been verified
  /// with [verifyOtp] (purpose `reset`).
  Future<void> resetPassword(String email, String newPassword) async {
    _check(Validators.password(newPassword));
    final key = email.trim().toLowerCase();
    final until = _resetVerified[key];
    if (until == null || DateTime.now().isAfter(until)) {
      _resetVerified.remove(key);
      throw AuthException('Invalid or expired code');
    }
    final user = _findByEmail(email);
    if (user == null) {
      throw AuthException('No account found with this email');
    }
    user.passwordHash = hashPassword(newPassword);
    await user.save();
    _resetVerified.remove(key);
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
    return user;
  }
}

final authRepositoryProvider =
    Provider<AuthRepository>((ref) => AuthRepository(ref));

/// Resolves the currently logged-in User from the users box using the
/// session's stored id. Stays synchronous so the header/profile read it cheaply.
final currentUserProvider = Provider<User?>((ref) {
  final userId = ref.watch(sessionProvider);
  if (userId == null) return null;
  return _box.get(userId);
});
