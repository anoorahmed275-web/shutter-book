import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/api_client.dart';
// Platform-specific save/share: browser download on web, file + viewer/share
// sheet on mobile/desktop.
import 'pdf_saver_io.dart' if (dart.library.js_interop) 'pdf_saver_web.dart'
    as saver;

/// Short, user-readable form of an exception for a SnackBar.
String _short(Object e) {
  final s = e.toString().replaceAll('\n', ' ');
  return s.length > 140 ? '${s.substring(0, 140)}…' : s;
}

/// Fetches the backend-generated invoice PDF and returns (bytes, filename).
/// Throws with a clear message on network/API failure or a non-PDF response.
Future<(Uint8List, String)> _fetchInvoice(
    ApiClient api, String orderId, String orderCode) async {
  final bytes = await api.getBytes('/orders/$orderId/invoice/');
  if (bytes.length < 5 ||
      bytes[0] != 0x25 || // %
      bytes[1] != 0x50 || // P
      bytes[2] != 0x44 || // D
      bytes[3] != 0x46) {
    // F
    throw Exception('Server did not return a PDF (${bytes.length} bytes)');
  }
  final safeCode = orderCode.isEmpty ? orderId : orderCode;
  return (bytes, 'Invoice-$safeCode.pdf');
}

/// Downloads the invoice — opens it in the device viewer (mobile) or triggers a
/// browser download (web).
Future<void> downloadAndOpenInvoice(
  BuildContext context,
  ApiClient api, {
  required String orderId,
  required String orderCode,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(content: Text('Preparing invoice…')));

  Uint8List bytes;
  String filename;
  try {
    (bytes, filename) = await _fetchInvoice(api, orderId, orderCode);
  } catch (e) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text('Download failed: ${_short(e)}')),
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

/// Shares the invoice PDF via the OS share sheet (mobile) or downloads it (web).
Future<void> shareInvoice(
  BuildContext context,
  ApiClient api, {
  required String orderId,
  required String orderCode,
  String? message,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(content: Text('Preparing invoice…')));

  Uint8List bytes;
  String filename;
  try {
    (bytes, filename) = await _fetchInvoice(api, orderId, orderCode);
  } catch (e) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text('Download failed: ${_short(e)}')),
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
