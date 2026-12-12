import 'dart:math';
import 'package:flutter/foundation.dart';
import 'app_env.dart';
import 'email_service.dart';

/// One-time codes for registration, password reset and email change.
/// A random code is emailed to the address; only it is accepted, for
/// [validity], with at most [maxAttempts] wrong tries.
class OtpService {
  OtpService({EmailService email = const EmailService()}) : _email = email;

  final EmailService _email;
  final _random = Random.secure();
  final Map<String, _Otp> _codes = {};

  static const validity = Duration(minutes: 10);
  static const maxAttempts = 5;

  String _key(String purpose, String email) =>
      '$purpose|${email.trim().toLowerCase()}';

  /// Creates a [length]-digit code for [email] and emails it.
  Future<void> send({
    required String email,
    required String purpose,
    required int length,
  }) async {
    final code = List.generate(length, (_) => _random.nextInt(10)).join();
    if (!AppEnv.emailConfigured && kDebugMode) {
      // Local development without SMTP settings: log the code instead.
      debugPrint('[OTP] $purpose code for $email: $code');
    } else {
      await _email.send(
        to: email.trim(),
        subject: '${AppEnv.mailFromName} verification code: $code',
        body: _body(code, purpose),
      );
    }
    _codes[_key(purpose, email)] =
        _Otp(code, DateTime.now().add(validity));
  }

  /// Returns true and consumes the code when it matches.
  bool verify({
    required String email,
    required String purpose,
    required String code,
  }) {
    final key = _key(purpose, email);
    final otp = _codes[key];
    if (otp == null) return false;
    if (DateTime.now().isAfter(otp.expiresAt) || otp.attempts >= maxAttempts) {
      _codes.remove(key);
      return false;
    }
    if (otp.code != code.trim()) {
      otp.attempts++;
      return false;
    }
    _codes.remove(key);
    return true;
  }

  String _body(String code, String purpose) {
    final reason = switch (purpose) {
      'reset' => 'reset your password',
      'email_change' => 'confirm your new email address',
      'password_change' => 'confirm your password change',
      _ => 'verify your email and create your account',
    };
    return 'Hello,\n\n'
        'Use this code to $reason in ${AppEnv.mailFromName}:\n\n'
        '    $code\n\n'
        'The code expires in ${validity.inMinutes} minutes. '
        'If you did not request it, you can ignore this email.\n';
  }
}

class _Otp {
  _Otp(this.code, this.expiresAt);
  final String code;
  final DateTime expiresAt;
  int attempts = 0;
}
