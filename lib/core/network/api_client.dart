import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/api_endpoints.dart';
import '../config/app_config.dart';
import '../storage/session_storage.dart';

/// Client HTTP unique de l'application.
/// L'en-tête Authorization est ajouté automatiquement si une session existe,
/// sauf si la requête fournit déjà le sien.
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
          InterceptorsWrapper(onRequest: _attachToken),
        );
    if (kDebugMode) {
      this.dio.interceptors.add(
            LogInterceptor(requestBody: true, responseBody: true),
          );
    }
  }

  final SessionStorage _storage;
  final Dio dio;

  Future<void> _attachToken(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!options.headers.containsKey(AppConfig.headerAuthorization)) {
      final token = await _storage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        final type = await _storage.getTokenType();
        options.headers[AppConfig.headerAuthorization] = '$type $token';
      }
    }
    handler.next(options);
  }

  /// Construit un en-tête Authorization explicite (ex. juste après le login,
  /// avant que la session soit persistée).
  static Options bearer(String token, String tokenType) => Options(
        headers: {AppConfig.headerAuthorization: '$tokenType $token'},
      );
}
