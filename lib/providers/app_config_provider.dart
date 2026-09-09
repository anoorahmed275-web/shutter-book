import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../services/api_client.dart';
import 'hive_boxes.dart';

/// Global app identity (name / tagline / logo) served by the backend at
/// `GET /app-config/`. Loaded from whatever base URL the app is pointed at, so
/// branding is controlled from the server — not hardcoded in the build.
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

  /// Last-resort values used only until the backend responds the first time.
  static const fallback = AppBranding(
    appName: 'ShutterBook',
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

/// Holds the current branding: seeded from the on-device cache for an instant,
/// offline-friendly first paint, then refreshed from the backend.
class AppConfigNotifier extends StateNotifier<AppBranding> {
  AppConfigNotifier(this._api) : super(_cached()) {
    refresh();
  }

  final ApiClient _api;

  static Box get _box => Hive.box(HiveBoxes.settings);

  static AppBranding _cached() {
    final raw = _box.get(_kAppConfigKey);
    return raw is Map ? AppBranding.fromMap(raw) : AppBranding.fallback;
  }

  Future<void> refresh() async {
    try {
      final res = await _api.get('/app-config/');
      if (res.statusCode == 200 && res.data is Map) {
        final branding = AppBranding.fromMap(res.data as Map);
        await _box.put(_kAppConfigKey, branding.toMap());
        if (mounted) state = branding;
      }
    } catch (e) {
      debugPrint('app-config refresh failed: $e');
    }
  }
}

final appConfigProvider =
    StateNotifierProvider<AppConfigNotifier, AppBranding>(
        (ref) => AppConfigNotifier(ref.watch(apiClientProvider)));
