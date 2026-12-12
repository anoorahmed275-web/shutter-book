import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Picks the studio logo image and keeps a copy in app storage.
class LogoStorage {
  const LogoStorage._();

  /// Lets the user choose an image and copies it into app storage.
  /// Returns the copy's path, or null if nothing was picked.
  static Future<String?> pickAndStore() async {
    final result =
        await FilePicker.platform.pickFiles(type: FileType.image, withData: false);
    final src = result?.files.single.path;
    if (src == null) return null;
    final dir = await getApplicationDocumentsDirectory();
    final ext = src.contains('.') ? src.substring(src.lastIndexOf('.')) : '';
    // New name each time so the image cache never shows the old logo.
    final dest =
        '${dir.path}/studio_logo_${DateTime.now().millisecondsSinceEpoch}$ext';
    await File(src).copy(dest);
    return dest;
  }

  /// Deletes a stored logo file, ignoring a missing one.
  static Future<void> delete(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
