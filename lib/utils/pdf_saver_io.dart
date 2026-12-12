import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<File> _write(String filename, Uint8List bytes) async {
  // Cache dir is the path covered by the share/open FileProviders on Android.
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$filename');
  await file.writeAsBytes(bytes, flush: true);
  return file;
}

/// Saves the PDF and opens it in the device's default viewer.
Future<void> savePdf(String filename, Uint8List bytes) async {
  final file = await _write(filename, bytes);
  await OpenFilex.open(file.path);
}

const _whatsApp = MethodChannel('pvg/whatsapp');

/// Saves the PDF and opens WhatsApp's chat with [phone] (international
/// digits) with the PDF attached. Falls back to the OS share sheet when
/// WhatsApp is not installed or the platform is not Android.
Future<void> sharePdfToWhatsApp(
    String filename, Uint8List bytes, String phone, String? text) async {
  final file = await _write(filename, bytes);
  if (Platform.isAndroid) {
    final ok = await _whatsApp.invokeMethod<bool>(
        'shareFile', {'path': file.path, 'phone': phone, 'text': text});
    if (ok == true) return;
  }
  await Share.shareXFiles(
    [XFile(file.path, mimeType: 'application/pdf')],
    text: text,
  );
}

/// Saves the PDF and opens the OS share sheet with it attached.
Future<void> sharePdf(String filename, Uint8List bytes, String? text) async {
  final file = await _write(filename, bytes);
  await Share.shareXFiles(
    [XFile(file.path, mimeType: 'application/pdf')],
    text: text,
  );
}
