import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/user.dart';
import '../services/api_client.dart';
import 'hive_boxes.dart';
import 'settings_provider.dart';

Box<User> get _box => Hive.box<User>(HiveBoxes.users);

/// API-backed auth against the PVGApp Django backend. Tokens live in the
/// secure [TokenStore]; the logged-in [User] is mirrored into the Hive users
/// box so [currentUserProvider] and the app header stay synchronous.
class AuthRepository {
  AuthRepository(this._api, this._tokens);

  final ApiClient _api;
  final TokenStore _tokens;

  /// Registers a studio owner. The backend creates the account, seeds the
  /// default categories, and issues an email-verification OTP.
  Future<User> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    String? businessName,
    String? address,
  }) async {
    final res = await _api.post('/auth/register/', data: {
      'name': name,
      'email': email,
      'phone': phone,
      'password': password,
      'businessName': businessName,
      'address': address,
    });
    if (res.statusCode == 201) {
      return User.fromJson(res.data['user'] as Map<String, dynamic>);
    }
    throw ApiException(
        apiErrorMessage(res.data, fallback: 'Registration failed'),
        res.statusCode);
  }

  /// Verifies an OTP for [purpose] (`register` | `reset` | `email_change`).
  Future<void> verifyOtp(String email, String code, String purpose) async {
    final res = await _api.post('/auth/verify-otp/',
        data: {'email': email, 'code': code, 'purpose': purpose});
    if (res.statusCode == 200) return;
    throw ApiException(
        apiErrorMessage(res.data, fallback: 'Invalid or expired code'),
        res.statusCode);
  }

  /// Logs in by email OR phone. Stores tokens and mirrors the user locally.
  Future<User> login(String identifier, String password) async {
    final res = await _api.post('/auth/login/',
        data: {'identifier': identifier, 'password': password});
    if (res.statusCode == 200) {
      await _tokens.save(
        access: res.data['access'] as String,
        refresh: res.data['refresh'] as String,
        userId: res.data['user']['id'] as String,
      );
      final user = User.fromJson(res.data['user'] as Map<String, dynamic>);
      await _box.put(user.id, user);
      return user;
    }
    throw ApiException(
        apiErrorMessage(res.data, fallback: 'Invalid credentials'),
        res.statusCode);
  }

  /// Requests a password-reset OTP. The backend never reveals whether the
  /// email exists, so this always succeeds.
  Future<void> forgotPassword(String email) async {
    await _api.post('/auth/forgot-password/', data: {'email': email});
  }

  /// Completes a password reset with the OTP code.
  Future<void> resetPassword(
      String email, String code, String newPassword) async {
    final res = await _api.post('/auth/reset-password/',
        data: {'email': email, 'code': code, 'newPassword': newPassword});
    if (res.statusCode == 200) return;
    throw ApiException(
        apiErrorMessage(res.data, fallback: 'Could not reset password'),
        res.statusCode);
  }

  /// Updates the current owner's studio profile.
  Future<User> updateProfile({
    String? name,
    String? email,
    String? phone,
    String? businessName,
    String? address,
    String? newPassword,
  }) async {
    final data = <String, dynamic>{
      if (name != null) 'name': name,
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      if (businessName != null) 'businessName': businessName,
      if (address != null) 'address': address,
      if (newPassword != null && newPassword.isNotEmpty)
        'newPassword': newPassword,
    };
    final res = await _api.patch('/auth/me/', data: data);
    if (res.statusCode == 200) {
      final user = User.fromJson(res.data as Map<String, dynamic>);
      await _box.put(user.id, user);
      return user;
    }
    throw ApiException(
        apiErrorMessage(res.data, fallback: 'Could not update profile'),
        res.statusCode);
  }

  /// Refreshes the cached current user from the backend.
  Future<User?> fetchMe() async {
    final res = await _api.get('/auth/me/');
    if (res.statusCode == 200) {
      final user = User.fromJson(res.data as Map<String, dynamic>);
      await _box.put(user.id, user);
      return user;
    }
    return null;
  }

  /// Blacklists the refresh token server-side and clears local tokens.
  Future<void> logout() async {
    final refresh = await _tokens.refreshToken;
    if (refresh != null) {
      try {
        await _api.post('/auth/logout/', data: {'refresh': refresh});
      } catch (_) {/* best effort */}
    }
    await _tokens.clear();
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(tokenStoreProvider),
  ),
);

/// Resolves the currently logged-in User from the mirrored users box using the
/// session's stored id. Stays synchronous so the header/profile read it cheaply.
final currentUserProvider = Provider<User?>((ref) {
  final userId = ref.watch(sessionProvider);
  if (userId == null) return null;
  return _box.get(userId);
});
