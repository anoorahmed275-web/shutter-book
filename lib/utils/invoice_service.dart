import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/customer.dart';
import '../models/order.dart';
import '../models/payment.dart';
import '../models/user.dart';
import 'contact_launcher.dart';
import 'invoice_pdf.dart';
import 'validators.dart';
// Platform-specific save/share: browser download on web, file + viewer/share
// sheet on mobile/desktop.
import 'pdf_saver_io.dart' if (dart.library.js_interop) 'pdf_saver_web.dart'
    as saver;

/// Short, user-readable form of an exception for a SnackBar.
String _short(Object e) {
  final s = e.toString().replaceAll('\n', ' ');
  return s.length > 140 ? '${s.substring(0, 140)}…' : s;
}

/// Generates the invoice PDF on the device and returns (bytes, filename).
Future<(Uint8List, String)> _buildInvoice(
  Order order,
  Customer? customer,
  List<Payment> payments,
  User? studio,
) async {
  final bytes = await InvoicePdf.build(
    order: order,
    customer: customer,
    payments: payments,
    studio: studio,
  );
  final safeCode = order.orderCode.isEmpty ? order.id : order.orderCode;
  return (bytes, 'Invoice-$safeCode.pdf');
}

/// Creates the invoice and opens it in the device viewer (mobile) or triggers
/// a browser download (web).
Future<void> downloadAndOpenInvoice(
  BuildContext context, {
  required Order order,
  required Customer? customer,
  required List<Payment> payments,
  required User? studio,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(content: Text('Preparing invoice…')));

  Uint8List bytes;
  String filename;
  try {
    (bytes, filename) = await _buildInvoice(order, customer, payments, studio);
  } catch (e) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text('Could not create the invoice: ${_short(e)}')),
    );
    return;
  }

  messenger.hideCurrentSnackBar();
  try {
    await saver.savePdf(filename, bytes);
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text('Could not open the invoice: ${_short(e)}')),
    );
  }
}

/// Sends the invoice PDF straight to the customer's WhatsApp chat.
Future<void> sendInvoiceOnWhatsApp(
  BuildContext context, {
  required Order order,
  required Customer? customer,
  required List<Payment> payments,
  required User? studio,
  String? message,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final phone = customer?.phone ?? '';
  if (!Validators.isPhone(phone)) {
    messenger.showSnackBar(SnackBar(
        content: Text(phone.trim().isEmpty
            ? 'No phone number'
            : 'This phone number is not valid')));
    return;
  }
  messenger.showSnackBar(const SnackBar(content: Text('Preparing invoice…')));
  Uint8List bytes;
  String filename;
  try {
    (bytes, filename) = await _buildInvoice(order, customer, payments, studio);
  } catch (e) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text('Could not create the invoice: ${_short(e)}')),
    );
    return;
  }
  messenger.hideCurrentSnackBar();
  try {
    await saver.sharePdfToWhatsApp(
        filename, bytes, whatsAppNumber(phone), message);
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text('Could not open WhatsApp: ${_short(e)}')),
    );
  }
}

/// Shares the invoice PDF via the OS share sheet (mobile) or downloads it (web).
Future<void> shareInvoice(
  BuildContext context, {
  required Order order,
  required Customer? customer,
  required List<Payment> payments,
  required User? studio,
  String? message,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(content: Text('Preparing invoice…')));

  Uint8List bytes;
  String filename;
  try {
    (bytes, filename) = await _buildInvoice(order, customer, payments, studio);
  } catch (e) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text('Could not create the invoice: ${_short(e)}')),
    );
    return;
  }

  messenger.hideCurrentSnackBar();
  try {
    await saver.sharePdf(filename, bytes, message);
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text('Could not share the invoice: ${_short(e)}')),
    );
  }
}
