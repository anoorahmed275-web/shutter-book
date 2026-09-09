import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Direct call / WhatsApp helpers for a customer's number. Kept in one place so
/// the Orders and Customers screens launch contacts identically.

/// Digits only — wa.me expects a bare international number (no +, spaces, etc.).
String _digits(String phone) => phone.replaceAll(RegExp(r'[^0-9]'), '');

/// Starts a phone call to [phone] through the device dialer.
Future<void> launchCall(BuildContext context, String phone) async {
  final messenger = ScaffoldMessenger.of(context);
  if (phone.trim().isEmpty) {
    messenger.showSnackBar(const SnackBar(content: Text('No phone number')));
    return;
  }
  final uri = Uri(scheme: 'tel', path: phone.trim());
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    messenger.showSnackBar(
        const SnackBar(content: Text('Could not start the call')));
  }
}

/// Opens a WhatsApp chat with [phone], optionally pre-filling [text].
Future<void> launchWhatsApp(BuildContext context, String phone,
    {String? text}) async {
  final messenger = ScaffoldMessenger.of(context);
  final number = _digits(phone);
  if (number.isEmpty) {
    messenger.showSnackBar(const SnackBar(content: Text('No phone number')));
    return;
  }
  final query = (text != null && text.isNotEmpty)
      ? '?text=${Uri.encodeComponent(text)}'
      : '';
  final uri = Uri.parse('https://wa.me/$number$query');
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    messenger
        .showSnackBar(const SnackBar(content: Text('Could not open WhatsApp')));
  }
}
