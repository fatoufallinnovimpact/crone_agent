import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/api_endpoints.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../models/auth_session_model.dart';
import '../models/user_profile_model.dart';
import '../models/user_session_model.dart';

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

  /// POST /auth/logout — Révoque le refresh token et invalide le jeton d'accès
  Future<void> logout({required String refreshToken}) async {
    try {
      await _client.dio.post(
        ApiEndpoints.logout,
        data: '',
        options: Options(
          headers: {AppConfig.headerRefreshToken: refreshToken},
        ),
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /auth/otp/request
  Future<void> requestOtp({
    required String phone,
    String type = 'PIN_RESET',
    String channel = 'SMS',
  }) async {
    try {
      await _client.dio.post(
        ApiEndpoints.authOtpRequest,
        data: {'phone': phone, 'type': type, 'channel': channel},
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /auth/otp/verify → retourne `setupToken`
  Future<String> verifyOtp({
    required String phone,
    required String code,
    String type = 'PIN_RESET',
  }) async {
    try {
      final res = await _client.dio.post(
        ApiEndpoints.authOtpVerify,
        data: {'phone': phone, 'code': code, 'type': type},
      );
      final body = res.data;
      if (body is Map<String, dynamic>) {
        final inner = body['data'];
        if (inner is Map<String, dynamic>) {
          final token = inner['setupToken'] ?? inner['token'];
          if (token != null && token.toString().isNotEmpty) {
            return token.toString();
          }
        } else if (body['setupToken'] is String) {
          return body['setupToken'] as String;
        }
      }
      throw const ApiException.key('errors.invalid_response');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /auth/pin — Définition / Réinitialisation du code PIN
  Future<void> setPin({
    required String setupToken,
    required String pin,
    required String pinConfirmation,
    String? dateOfBirth,
  }) async {
    try {
      final isoDob = Formatters.toIsoDate(dateOfBirth);
      await _client.dio.post(
        ApiEndpoints.authPin,
        data: {
          'setupToken': setupToken,
          'pin': pin,
          'pinConfirmation': pinConfirmation,
          'dateOfBirth': ?isoDob,
        },
      );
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

  /// PUT /auth/users/me
  Future<UserProfileModel> updateCurrentUser({
    required String firstName,
    required String lastName,
    String? email,
    String? gender,
    String? dateOfBirth,
    String? address,
    String? country,
    String? preferredLanguage,
  }) async {
    try {
      final isoDob = Formatters.toIsoDate(dateOfBirth);
      final trimmedEmail = email?.trim();
      final trimmedGender = gender?.trim();
      final trimmedAddress = address?.trim();
      final trimmedCountry = country?.trim().toUpperCase();
      final trimmedLang = preferredLanguage?.trim().toLowerCase();
      final validCountry = trimmedCountry != null &&
          RegExp(r'^[A-Z]{2}$').hasMatch(trimmedCountry);
      final validGender = trimmedGender != null &&
          RegExp(r'^(M|F|Other)$').hasMatch(trimmedGender);
      final payload = <String, dynamic>{
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        if (trimmedEmail != null && trimmedEmail.isNotEmpty)
          'email': trimmedEmail,
        if (validGender) 'gender': trimmedGender,
        'dateOfBirth': ?isoDob,
        if (trimmedAddress != null && trimmedAddress.isNotEmpty)
          'address': trimmedAddress,
        if (validCountry) 'country': trimmedCountry,
        if (trimmedLang != null && trimmedLang.isNotEmpty)
          'preferredLanguage': trimmedLang,
      };
      if (kDebugMode) {
        debugPrint('[PUT /auth/users/me] request: $payload');
      }
      final res = await _client.dio.put(
        ApiEndpoints.authUsersMe,
        data: payload,
      );
      if (kDebugMode) {
        debugPrint('[PUT /auth/users/me] response: ${res.data}');
      }
      if (res.data is Map && res.data['success'] == false) {
        final msg = res.data['message']?.toString();
        throw ApiException(
          message: (msg != null && msg.isNotEmpty) ? msg : null,
          messageKey: (msg == null || msg.isEmpty) ? 'errors.bad_request' : null,
          statusCode: res.statusCode,
          code: res.data['errorCode']?.toString(),
        );
      }
      return UserProfileModel.fromEnvelope(res.data) ??
          await getCurrentUser();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// PATCH /auth/users/me/preferences
  Future<void> updatePreferences({required String preferredLanguage}) async {
    try {
      await _client.dio.patch(
        ApiEndpoints.authUsersMePreferences,
        data: {'preferredLanguage': preferredLanguage},
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// GET /auth/users/me/avatar
  Future<Uint8List?> getAvatarBytes() async {
    try {
      final res = await _client.dio.get<List<int>>(
        ApiEndpoints.authUsersMeAvatar,
        options: Options(responseType: ResponseType.bytes),
      );
      final data = res.data;
      if (data != null && data.isNotEmpty) return Uint8List.fromList(data);
      return null;
    } on DioException {
      return null;
    }
  }

  /// POST /auth/users/me/avatar
  Future<void> uploadAvatar(File imageFile) async {
    try {
      final fileName = imageFile.path.split('/').last;
      final ext = fileName.split('.').last.toLowerCase();
      final subType = ext == 'png' ? 'png' : 'jpeg';
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          imageFile.path,
          filename: fileName,
          contentType: DioMediaType('image', subType),
        ),
      });
      await _client.dio.post(
        ApiEndpoints.authUsersMeAvatar,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// DELETE /auth/users/me/avatar
  Future<void> deleteAvatar() async {
    try {
      await _client.dio.delete(ApiEndpoints.authUsersMeAvatar);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /auth/users/me/security/pin?oldPin=...&newPin=...
  Future<void> changePin({
    required String oldPin,
    required String newPin,
  }) async {
    try {
      await _client.dio.post(
        ApiEndpoints.authUsersMeSecurityPin,
        queryParameters: {'oldPin': oldPin, 'newPin': newPin},
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// DELETE /auth/users/me/security/pin
  Future<void> disablePin({required String pin}) async {
    try {
      await _client.dio.delete(
        ApiEndpoints.authUsersMeSecurityPin,
        data: {'pin': pin},
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /auth/users/me/phone/initiate
  Future<void> initiatePhoneChange({
    required String pin,
    required String newPhone,
  }) async {
    try {
      await _client.dio.post(
        ApiEndpoints.authPhoneChangeInitiate,
        data: {'pin': pin, 'newPhone': newPhone},
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /auth/users/me/phone/confirm
  Future<void> confirmPhoneChange({
    required String newPhone,
    required String oldPhoneOtp,
    required String newPhoneOtp,
  }) async {
    try {
      await _client.dio.post(
        ApiEndpoints.authPhoneChangeConfirm,
        data: {
          'newPhone': newPhone,
          'oldPhoneOtp': oldPhoneOtp,
          'newPhoneOtp': newPhoneOtp,
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// GET /auth/users/me/sessions
  Future<List<UserSessionModel>> getSessions() async {
    try {
      final res = await _client.dio.get(ApiEndpoints.authUsersMeSessions);
      return UserSessionModel.listFromEnvelope(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /auth/users/me/sessions/{sessionId}/revoke
  Future<void> revokeSession(String sessionId) async {
    try {
      await _client.dio.post(
        ApiEndpoints.authUsersMeSessionRevoke(sessionId),
        data: '',
      );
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
