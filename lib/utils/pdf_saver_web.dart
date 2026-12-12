import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

/// Triggers a browser download of [bytes] as [filename].
void _download(String filename, Uint8List bytes) {
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'application/pdf'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = filename
    ..style.display = 'none';
  web.document.body!.appendChild(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
}

/// On web there is no external viewer — download the PDF instead.
Future<void> savePdf(String filename, Uint8List bytes) async {
  _download(filename, bytes);
}

/// Web cannot attach files to WhatsApp; download the PDF instead.
Future<void> sharePdfToWhatsApp(
    String filename, Uint8List bytes, String phone, String? text) async {
  _download(filename, bytes);
}

/// Web has no reliable file-share to WhatsApp; download the PDF instead.
Future<void> sharePdf(String filename, Uint8List bytes, String? text) async {
  _download(filename, bytes);
}
