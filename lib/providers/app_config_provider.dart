import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'hive_boxes.dart';

/// Global app identity (name / tagline / logo). The app runs fully on-device,
/// so this is the built-in branding (plus any value cached on the device by an
/// earlier online build). The logo falls back to the bundled asset.
@immutable
class AppBranding {
  final String appName;
  final String tagline;

  /// Full base64 data URI (e.g. "data:image/png;base64,…") or '' when unset.
  final String logoBase64;

  const AppBranding({
    required this.appName,
    required this.tagline,
    required this.logoBase64,
  });

  /// Built-in branding.
  static const fallback = AppBranding(
    appName: 'PVG App',
    tagline: 'Photography Studio Manager',
    logoBase64: '',
  );

  factory AppBranding.fromMap(Map<dynamic, dynamic> map) {
    final name = (map['appName'] as String?)?.trim();
    return AppBranding(
      appName: (name != null && name.isNotEmpty) ? name : fallback.appName,
      tagline: (map['tagline'] as String?) ?? fallback.tagline,
      logoBase64: (map['logoBase64'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() =>
      {'appName': appName, 'tagline': tagline, 'logoBase64': logoBase64};

  /// Decoded logo bytes, or null when no logo is set / it can't be decoded.
  Uint8List? get logoBytes {
    if (logoBase64.isEmpty) return null;
    try {
      final comma = logoBase64.indexOf(',');
      final data = comma >= 0 ? logoBase64.substring(comma + 1) : logoBase64;
      return base64Decode(data);
    } catch (_) {
      return null;
    }
  }
}

const _kAppConfigKey = 'app_branding';

/// Holds the current branding: the value cached on this device if there is
/// one, otherwise the built-in [AppBranding.fallback].
class AppConfigNotifier extends StateNotifier<AppBranding> {
  AppConfigNotifier() : super(_cached());

  static Box get _box => Hive.box(HiveBoxes.settings);

  static AppBranding _cached() {
    final raw = _box.get(_kAppConfigKey);
    return raw is Map ? AppBranding.fromMap(raw) : AppBranding.fallback;
  }
}

final appConfigProvider =
    StateNotifierProvider<AppConfigNotifier, AppBranding>(
        (ref) => AppConfigNotifier());
