import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'validators.dart';

/// Direct call / WhatsApp helpers for a customer's number. Kept in one place so
/// the Orders and Customers screens launch contacts identically.

/// Default country code added to local 10-digit numbers for WhatsApp.
const _defaultCountryCode = '91';

/// wa.me expects a bare international number (no +, spaces, etc.). A local
/// 10-digit number (optionally with a leading 0) gets the default country code.
String whatsAppNumber(String phone) {
  var d = Validators.digitsOf(phone);
  if (d.length == 11 && d.startsWith('0')) d = d.substring(1);
  if (d.length == 10) d = '$_defaultCountryCode$d';
  return d;
}

/// Starts a phone call to [phone] through the device dialer.
Future<void> launchCall(BuildContext context, String phone) async {
  final messenger = ScaffoldMessenger.of(context);
  if (!Validators.isPhone(phone)) {
    messenger.showSnackBar(SnackBar(
        content: Text(phone.trim().isEmpty
            ? 'No phone number'
            : 'This phone number is not valid')));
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
  if (!Validators.isPhone(phone)) {
    messenger.showSnackBar(SnackBar(
        content: Text(phone.trim().isEmpty
            ? 'No phone number'
            : 'This phone number is not valid')));
    return;
  }
  final number = whatsAppNumber(phone);
  final query = (text != null && text.isNotEmpty)
      ? '?text=${Uri.encodeComponent(text)}'
      : '';
  final uri = Uri.parse('https://wa.me/$number$query');
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    messenger
        .showSnackBar(const SnackBar(content: Text('Could not open WhatsApp')));
  }
}
