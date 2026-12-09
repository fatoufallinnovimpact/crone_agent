import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/api_endpoints.dart';
import '../config/app_config.dart';
import '../storage/session_storage.dart';
import '../utils/jwt_utils.dart';

/// Client HTTP unique de l'application avec gestion automatique du
/// rafraîchissement de session (`POST /auth/refresh`, single-flight).
class ApiClient {
  ApiClient({required this._storage, Dio? dio})
      : dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: ApiEndpoints.apiBase,
                connectTimeout: AppConfig.connectTimeout,
                receiveTimeout: AppConfig.receiveTimeout,
                headers: {
                  AppConfig.headerAccept: AppConfig.mimeJson,
                  AppConfig.headerContentType: AppConfig.mimeJson,
                },
              ),
            ) {
    this.dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: _attachToken,
            onError: _onError,
          ),
        );
    if (kDebugMode) {
      this.dio.interceptors.add(
            LogInterceptor(requestBody: true, responseBody: true),
          );
    }
  }

  final SessionStorage _storage;
  final Dio dio;

  late final Dio _refreshDio = Dio(
    BaseOptions(
      baseUrl: ApiEndpoints.apiBase,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      headers: {
        AppConfig.headerAccept: AppConfig.mimeJson,
        AppConfig.headerContentType: AppConfig.mimeJson,
      },
    ),
  );

  Future<String?>? _refreshInFlight;

  static const String _retriedKey = '_auth_retried';

  bool _isPublicAuthPath(String path) =>
      path == ApiEndpoints.login ||
      path == ApiEndpoints.authRefresh ||
      path == ApiEndpoints.authLoginBiometricChallenge ||
      path == ApiEndpoints.authLoginBiometric ||
      path == ApiEndpoints.authOtpRequest ||
      path == ApiEndpoints.authOtpVerify ||
      path == ApiEndpoints.authPin;

  Future<void> _attachToken(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!options.headers.containsKey(AppConfig.headerAuthorization) &&
        !_isPublicAuthPath(options.path)) {
      var token = await _storage.getAccessToken();
      if (token != null &&
          token.isNotEmpty &&
          JwtUtils.isExpiredOrExpiringSoon(token)) {
        final refreshed = await _refreshAccessToken();
        if (refreshed != null && refreshed.isNotEmpty) {
          token = refreshed;
        }
      }
      if (token != null && token.isNotEmpty) {
        final type = await _storage.getTokenType();
        options.headers[AppConfig.headerAuthorization] = '$type $token';
      }
    }
    handler.next(options);
  }

  Future<void> _onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final req = err.requestOptions;
    final alreadyRetried = req.extra[_retriedKey] == true;

    if (err.response?.statusCode == 401 &&
        !alreadyRetried &&
        !_isPublicAuthPath(req.path) &&
        req.path != ApiEndpoints.logout) {
      final newToken = await _refreshAccessToken();
      if (newToken != null && newToken.isNotEmpty) {
        try {
          final type = await _storage.getTokenType();
          req.headers[AppConfig.headerAuthorization] = '$type $newToken';
          req.extra[_retriedKey] = true;
          final response = await dio.fetch<dynamic>(req);
          handler.resolve(response);
          return;
        } on DioException catch (retryErr) {
          handler.next(retryErr);
          return;
        }
      }
    }
    handler.next(err);
  }

  /// Un seul appel `POST /auth/refresh` à la fois pour éviter les collisions
  /// de rotation de refreshToken.
  Future<String?> _refreshAccessToken() {
    _refreshInFlight ??= _performRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
    return _refreshInFlight!;
  }

  Future<String?> _performRefresh() async {
    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) return null;

      final res = await _refreshDio.post(
        ApiEndpoints.authRefresh,
        data: {'refreshToken': refreshToken},
      );
      final body = res.data;
      if (body is! Map || body['success'] != true || body['data'] is! Map) {
        return null;
      }

      final data = Map<String, dynamic>.from(body['data'] as Map);
      final newAccess = data['accessToken']?.toString() ?? '';
      if (newAccess.isEmpty) return null;

      final newRefresh = data['refreshToken']?.toString();
      final tokenType =
          data['tokenType']?.toString() ?? AppConfig.defaultTokenType;
      final userId =
          data['userId']?.toString() ?? (await _storage.getUserId()) ?? '';
      final phone = (await _storage.getPhone()) ?? data['phone']?.toString() ?? '';

      await _storage.saveSession(
        accessToken: newAccess,
        refreshToken:
            (newRefresh != null && newRefresh.isNotEmpty) ? newRefresh : refreshToken,
        tokenType: tokenType,
        userId: userId,
        phone: phone,
        accessExpiresAt: data['accessTokenExpiresAt'] as int?,
        refreshExpiresAt: data['refreshTokenExpiresAt'] as int?,
      );
      return newAccess;
    } catch (e) {
      debugPrint('[API] Refresh token échoué: $e');
      return null;
    }
  }

  /// Construit un en-tête Authorization explicite (ex. juste après le login,
  /// avant que la session soit persistée).
  static Options bearer(String token, String tokenType) => Options(
        headers: {AppConfig.headerAuthorization: '$tokenType $token'},
      );
}
