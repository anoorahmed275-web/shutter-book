import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/user.dart';
import 'hive_boxes.dart';
import 'settings_provider.dart';

Box<User> get _box => Hive.box<User>(HiveBoxes.users);

String hashPassword(String raw) => sha256.convert(utf8.encode(raw)).toString();

/// Hardcoded OTP for the prototype's forgot-password flow — no real email
/// is sent. Per spec: '123456' is always the correct code.
const String kPrototypeOtp = '123456';

class AuthRepository {
  User register({
    required String name,
    required String email,
    required String phone,
    required String password,
    String? businessName,
    String? address,
    String? logoPath,
  }) {
    final user = User(
      id: const Uuid().v4(),
      name: name,
      email: email,
      phone: phone,
      passwordHash: hashPassword(password),
      businessName: businessName,
      address: address,
      logoPath: logoPath,
    );
    _box.put(user.id, user);
    return user;
  }

  User? findByEmailOrPhone(String value) {
    final v = value.trim().toLowerCase();
    for (final u in _box.values) {
      if (u.email.toLowerCase() == v || u.phone == value.trim()) return u;
    }
    return null;
  }

  User? findByEmail(String email) {
    final v = email.trim().toLowerCase();
    for (final u in _box.values) {
      if (u.email.toLowerCase() == v) return u;
    }
    return null;
  }

  User? login(String emailOrPhone, String password) {
    final user = findByEmailOrPhone(emailOrPhone);
    if (user == null) return null;
    if (user.passwordHash != hashPassword(password)) return null;
    return user;
  }

  void resetPassword(User user, String newPassword) {
    user.passwordHash = hashPassword(newPassword);
    user.save();
  }

  void updateProfile(User user,
      {String? name,
      String? email,
      String? phone,
      String? businessName,
      String? address,
      String? logoPath,
      String? newPassword}) {
    if (name != null) user.name = name;
    if (email != null) user.email = email;
    if (phone != null) user.phone = phone;
    if (businessName != null) user.businessName = businessName;
    if (address != null) user.address = address;
    if (logoPath != null) user.logoPath = logoPath;
    if (newPassword != null && newPassword.isNotEmpty) {
      user.passwordHash = hashPassword(newPassword);
    }
    user.save();
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository());

/// Resolves the currently logged-in User object from the session's stored
/// id. Hive lookups are synchronous, so this stays cheap to watch.
final currentUserProvider = Provider<User?>((ref) {
  final userId = ref.watch(sessionProvider);
  if (userId == null) return null;
  return _box.get(userId);
});
