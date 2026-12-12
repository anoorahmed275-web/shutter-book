import 'package:flutter/foundation.dart';
import 'package:mailer/mailer.dart' as mailer;
import 'package:mailer/smtp_server.dart';
import 'app_env.dart';

/// Raised when an email could not be sent; [message] is user-presentable.
class EmailException implements Exception {
  EmailException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Sends plain-text email through the SMTP server configured in `.env`.
class EmailService {
  const EmailService();

  SmtpServer get _server => SmtpServer(
        AppEnv.smtpHost,
        port: AppEnv.smtpPort,
        ssl: AppEnv.smtpSsl,
        username: AppEnv.smtpUsername,
        password: AppEnv.smtpPassword,
      );

  /// [to] is one address or a list of addresses.
  Future<void> send({
    required Object to,
    required String subject,
    required String body,
    String? replyTo,
  }) async {
    if (!AppEnv.emailConfigured) {
      throw EmailException(
          'Email is not set up for this build. Please contact support.');
    }
    final message = mailer.Message()
      ..from = mailer.Address(AppEnv.mailFromEmail, AppEnv.mailFromName)
      ..recipients.addAll(to is List<String> ? to : [to as String])
      ..subject = subject
      ..text = body;
    if (replyTo != null && replyTo.isNotEmpty) {
      message.headers['Reply-To'] = replyTo;
    }
    try {
      await mailer.send(message, _server,
          timeout: const Duration(seconds: 30));
    } catch (e) {
      debugPrint('Email send failed: $e');
      throw EmailException(
          'Could not send the email. Check your connection and try again.');
    }
  }
}
