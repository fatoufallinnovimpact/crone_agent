import 'package:dio/dio.dart';

import '../../../../core/config/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../models/auth_session_model.dart';
import '../models/user_profile_model.dart';

/// Appels HTTP d'authentification (mêmes endpoints que Crone Marchand).
class AuthRemoteDataSource {
  AuthRemoteDataSource(this._client);

  final ApiClient _client;

  /// POST /auth/login
  Future<AuthSessionModel> login({
    required String phone,
    required String pin,
  }) async {
    try {
      final res = await _client.dio.post(
        ApiEndpoints.login,
        data: {'phone': phone, 'pin': pin},
      );
      return _parseSession(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /auth/login/biometric/challenge
  Future<String> requestBiometricChallenge({required String phone}) async {
    try {
      final res = await _client.dio.post(
        ApiEndpoints.authLoginBiometricChallenge,
        data: {'phone': phone},
      );
      final data = res.data;
      if (data is Map<String, dynamic>) {
        final inner = data['data'];
        if (inner is Map<String, dynamic>) {
          final c = inner['challenge'] ?? inner['nonce'] ?? inner['challengeString'];
          if (c != null) return c.toString();
        } else if (inner is String) {
          return inner;
        }
        final c = data['challenge'] ?? data['nonce'];
        if (c is String) return c;
      } else if (data is String) {
        return data;
      }
      throw const ApiException.key('errors.invalid_response');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /auth/login/biometric
  Future<AuthSessionModel> loginBiometric({
    required String phone,
    required String signedChallenge,
  }) async {
    try {
      final res = await _client.dio.post(
        ApiEndpoints.authLoginBiometric,
        data: {'phone': phone, 'signedChallenge': signedChallenge},
      );
      return _parseSession(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /auth/users/me/security/biometric
  Future<void> activateBiometric({
    required String pin,
    required String biometricPublicKey,
  }) async {
    try {
      await _client.dio.post(
        ApiEndpoints.authUsersMeSecurityBiometric,
        data: {'pin': pin, 'biometricPublicKey': biometricPublicKey},
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// GET /auth/users/me
  Future<UserProfileModel> getCurrentUser({Options? options}) async {
    try {
      final res = await _client.dio.get(
        ApiEndpoints.authUsersMe,
        options: options,
      );
      final user = UserProfileModel.fromEnvelope(res.data);
      if (user == null) throw const ApiException.key('errors.invalid_response');
      return user;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  AuthSessionModel _parseSession(dynamic body) {
    final session = AuthSessionModel.fromEnvelope(body);
    if (session == null || !session.isValid) {
      final msg = body is Map ? body['message']?.toString() : null;
      throw msg != null && msg.isNotEmpty
          ? ApiException(message: msg)
          : const ApiException.key('errors.invalid_credentials');
    }
    return session;
  }
}
