import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Base URL for the PVGApp backend.
///
/// Override at build/run time with:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.5:8000/api/v1
/// Defaults: Android emulator reaches the host machine at 10.0.2.2; everything
/// else (desktop/web/iOS-sim) uses localhost.
String resolveBaseUrl() {
  const override = String.fromEnvironment('API_BASE_URL');
  if (override.isNotEmpty) return override;
  // Local dev defaults (Android emulator reaches the host at 10.0.2.2; everything
  // else uses localhost). Uncomment to run against a local backend:
  //   if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
  //     return 'http://10.0.2.2:8000/api/v1';
  //   }
  //   return 'http://127.0.0.1:8000/api/v1';
  return 'https://orange-donkey-207003.hostingersite.com/api/v1';
}

/// Persists JWT tokens (and the active user id) in the platform secure store.
class TokenStore {
  TokenStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _kAccess = 'pvg_access';
  static const _kRefresh = 'pvg_refresh';
  static const _kUserId = 'pvg_user_id';

  Future<String?> get accessToken => _storage.read(key: _kAccess);
  Future<String?> get refreshToken => _storage.read(key: _kRefresh);
  Future<String?> get userId => _storage.read(key: _kUserId);

  Future<bool> get hasSession async => (await accessToken) != null;

  Future<void> save({
    required String access,
    required String refresh,
    String? userId,
  }) async {
    await _storage.write(key: _kAccess, value: access);
    await _storage.write(key: _kRefresh, value: refresh);
    if (userId != null) await _storage.write(key: _kUserId, value: userId);
  }

  Future<void> updateAccess(String access, {String? refresh}) async {
    await _storage.write(key: _kAccess, value: access);
    if (refresh != null) await _storage.write(key: _kRefresh, value: refresh);
  }

  Future<void> clear() async {
    await _storage.delete(key: _kAccess);
    await _storage.delete(key: _kRefresh);
    await _storage.delete(key: _kUserId);
  }
}

/// Thin wrapper over Dio: injects the bearer token, transparently refreshes it
/// on 401, and exposes helpers the repositories use.
class ApiClient {
  ApiClient(this._tokens) {
    _dio = Dio(BaseOptions(
      baseUrl: resolveBaseUrl(),
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      // Don't throw on 4xx — repositories inspect status codes themselves.
      validateStatus: (s) => s != null && s < 500,
    ));
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _tokens.accessToken;
        if (token != null && options.headers['Authorization'] == null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onResponse: (response, handler) async {
        // Attempt a one-time refresh + retry when the access token expired.
        if (response.statusCode == 401 &&
            !_isAuthPath(response.requestOptions.path)) {
          final retried = await _refreshAndRetry(response.requestOptions);
          if (retried != null) return handler.resolve(retried);
        }
        handler.next(response);
      },
    ));
  }

  late final Dio _dio;
  final TokenStore _tokens;

  bool _isAuthPath(String path) =>
      path.contains('/auth/login') ||
      path.contains('/auth/register') ||
      path.contains('/auth/token/refresh') ||
      path.contains('/auth/forgot-password') ||
      path.contains('/auth/reset-password') ||
      path.contains('/auth/verify-otp');

  Future<Response?> _refreshAndRetry(RequestOptions original) async {
    final refresh = await _tokens.refreshToken;
    if (refresh == null) return null;
    try {
      // Bare Dio (no interceptors) to avoid recursion.
      final bare = Dio(BaseOptions(baseUrl: resolveBaseUrl()));
      final r =
          await bare.post('/auth/token/refresh/', data: {'refresh': refresh});
      if (r.statusCode == 200 && r.data is Map && r.data['access'] != null) {
        await _tokens.updateAccess(
          r.data['access'] as String,
          refresh: r.data['refresh'] as String?,
        );
        original.headers['Authorization'] = 'Bearer ${r.data['access']}';
        return await _dio.fetch(original);
      }
    } on DioException {
      // fall through — session is effectively dead
    }
    await _tokens.clear();
    return null;
  }

  // --- HTTP helpers -------------------------------------------------------

  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query}) =>
      _dio.get(path, queryParameters: query);

  /// Fetches a binary payload (e.g. a generated PDF) with the bearer token.
  Future<Uint8List> getBytes(String path) async {
    final res = await _dio.get<List<int>>(
      path,
      options: Options(responseType: ResponseType.bytes),
    );
    if (res.statusCode != 200) {
      throw ApiException('Server returned ${res.statusCode}', res.statusCode);
    }
    return Uint8List.fromList(res.data ?? const <int>[]);
  }

  Future<Response<dynamic>> getAbsolute(String url) =>
      _dio.getUri(Uri.parse(url));

  Future<Response<dynamic>> post(String path, {Object? data}) =>
      _dio.post(path, data: data);

  Future<Response<dynamic>> patch(String path, {Object? data}) =>
      _dio.patch(path, data: data);

  Future<Response<dynamic>> delete(String path) => _dio.delete(path);

  /// Fetches every page of a paginated list endpoint, returning the combined
  /// `results`. Falls back to a plain list if the endpoint isn't paginated.
  Future<List<dynamic>> listAll(String path,
      {Map<String, dynamic>? query}) async {
    final out = <dynamic>[];
    Response<dynamic> res = await get(path, query: query);
    while (true) {
      final data = res.data;
      if (data is List) {
        out.addAll(data);
        break;
      }
      if (data is Map && data['results'] is List) {
        out.addAll(data['results'] as List);
        final next = data['next'];
        if (next is String && next.isNotEmpty) {
          res = await getAbsolute(next);
          continue;
        }
      }
      break;
    }
    return out;
  }
}

/// Raised by repositories when the API returns an error, carrying a
/// user-presentable message extracted from the DRF response body.
class ApiException implements Exception {
  ApiException(this.message, [this.statusCode]);
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

/// Best-effort human message from a DRF error response body.
/// DRF returns `{"detail": "..."}` or `{"field": ["msg", ...]}`.
String apiErrorMessage(dynamic data,
    {String fallback = 'Something went wrong'}) {
  if (data is Map) {
    if (data['detail'] is String) return data['detail'] as String;
    for (final v in data.values) {
      if (v is List && v.isNotEmpty) return v.first.toString();
      if (v is String) return v;
    }
  }
  return fallback;
}

/// Secure token store (single instance).
final tokenStoreProvider = Provider<TokenStore>((ref) => TokenStore());

/// The configured API client used by every repository.
final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(tokenStoreProvider)),
);
