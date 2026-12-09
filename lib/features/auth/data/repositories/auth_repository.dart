import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../../../core/biometric/biometric_service.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../../core/utils/jwt_utils.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/auth_session_model.dart';
import '../models/user_profile_model.dart';
import '../models/user_session_model.dart';

/// Le compte authentifié n'a pas le rôle AGENT (client ou marchand refusé).
class AgentAccessDeniedException implements Exception {
  const AgentAccessDeniedException();
}

/// L'utilisateur a annulé l'invite Face ID / empreinte.
class BiometricCancelledException implements Exception {
  const BiometricCancelledException();
}

abstract class AuthRepository {
  Future<String?> getSavedPhone();
  Future<String?> getSavedAgentName();
  Future<bool> hasRestorableSession();
  Future<void> savePhone(String fullPhone);

  Future<UserProfileModel> getCurrentUser();

  Future<UserProfileModel> updateCurrentUser({
    required String firstName,
    required String lastName,
    String? email,
    String? gender,
    String? dateOfBirth,
    String? address,
    String? country,
    String? preferredLanguage,
  });

  Future<void> updatePreferences({required String preferredLanguage});
  Future<Uint8List?> getAvatarBytes();
  Future<void> uploadAvatar(File imageFile);
  Future<void> deleteAvatar();

  Future<void> changePin({required String oldPin, required String newPin});
  Future<void> disablePin({required String pin});
  Future<void> initiatePhoneChange({required String pin, required String newPhone});
  Future<void> confirmPhoneChange({
    required String newPhone,
    required String oldPhoneOtp,
    required String newPhoneOtp,
  });
  Future<List<UserSessionModel>> getSessions();
  Future<void> revokeSession(String sessionId);

  Future<UserProfileModel> loginWithPin({
    required String phone,
    required String pin,
  });

  Future<UserProfileModel> loginWithBiometric({
    required String phone,
    required String reason,
  });

  Future<void> requestPinResetOtp({
    required String phone,
    required String channel,
  });
  Future<String> verifyPinResetOtp({
    required String phone,
    required String code,
  });
  Future<void> resetPin({
    required String setupToken,
    required String pin,
    String? dateOfBirth,
  });

  Future<void> enableBiometric(String pin);
  Future<void> declineBiometric();
  Future<void> logout();
}

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this._remote,
    required this._storage,
    required BiometricService biometricService,
  }) : _biometric = biometricService;

  final AuthRemoteDataSource _remote;
  final SessionStorage _storage;
  final BiometricService _biometric;

  @override
  Future<String?> getSavedPhone() => _storage.getPhone();

  @override
  Future<String?> getSavedAgentName() => _storage.getAgentName();

  @override
  Future<bool> hasRestorableSession() async {
    final phone = await _storage.getPhone();
    return phone != null && phone.isNotEmpty;
  }

  @override
  Future<void> savePhone(String fullPhone) => _storage.savePhone(fullPhone);

  @override
  Future<UserProfileModel> getCurrentUser() async {
    final user = await _remote.getCurrentUser();
    if (user.fullName.isNotEmpty) {
      await _storage.saveAgentName(user.fullName);
    }
    return user;
  }

  @override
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
    final updated = await _remote.updateCurrentUser(
      firstName: firstName,
      lastName: lastName,
      email: email,
      gender: gender,
      dateOfBirth: dateOfBirth,
      address: address,
      country: country,
      preferredLanguage: preferredLanguage,
    );
    if (updated.fullName.isNotEmpty) {
      await _storage.saveAgentName(updated.fullName);
    }
    return updated;
  }

  @override
  Future<void> updatePreferences({required String preferredLanguage}) =>
      _remote.updatePreferences(preferredLanguage: preferredLanguage);

  @override
  Future<Uint8List?> getAvatarBytes() => _remote.getAvatarBytes();

  @override
  Future<void> uploadAvatar(File imageFile) => _remote.uploadAvatar(imageFile);

  @override
  Future<void> deleteAvatar() => _remote.deleteAvatar();

  @override
  Future<void> changePin({required String oldPin, required String newPin}) async {
    await _remote.changePin(oldPin: oldPin, newPin: newPin);
    if (await _biometric.isBiometricEnabled()) {
      await _biometric.saveSecuredPin(newPin);
    }
  }

  @override
  Future<void> disablePin({required String pin}) =>
      _remote.disablePin(pin: pin);

  @override
  Future<void> initiatePhoneChange({
    required String pin,
    required String newPhone,
  }) =>
      _remote.initiatePhoneChange(pin: pin, newPhone: newPhone);

  @override
  Future<void> confirmPhoneChange({
    required String newPhone,
    required String oldPhoneOtp,
    required String newPhoneOtp,
  }) async {
    await _remote.confirmPhoneChange(
      newPhone: newPhone,
      oldPhoneOtp: oldPhoneOtp,
      newPhoneOtp: newPhoneOtp,
    );
    await _storage.savePhone(newPhone);
  }

  @override
  Future<List<UserSessionModel>> getSessions() => _remote.getSessions();

  @override
  Future<void> revokeSession(String sessionId) =>
      _remote.revokeSession(sessionId);

  @override
  Future<UserProfileModel> loginWithPin({
    required String phone,
    required String pin,
  }) async {
    final session = await _remote.login(phone: phone, pin: pin);
    final user = await _verifyAgentAndPersist(session, phone);
    if (await _biometric.isBiometricEnabled()) {
      await _biometric.saveSecuredPin(pin);
    }
    return user;
  }

  @override
  Future<UserProfileModel> loginWithBiometric({
    required String phone,
    required String reason,
  }) async {
    final ok = await _biometric.authenticateLocally(reason: reason);
    if (!ok) throw const BiometricCancelledException();

    final securedPin = await _biometric.getSecuredPin();
    AuthSessionModel session;
    try {
      final challenge = await _remote.requestBiometricChallenge(phone: phone);
      final signed = await _biometric.signChallenge(challenge);
      if (signed == null) {
        throw const ApiException.key('errors.biometric_key_missing');
      }
      session = await _remote.loginBiometric(
        phone: phone,
        signedChallenge: signed,
      );
    } catch (e) {
      debugPrint('[AUTH] Biométrie serveur non aboutie ($e) → fallback PIN');
      if (securedPin == null || securedPin.isEmpty) rethrow;
      session = await _remote.login(phone: phone, pin: securedPin);
    }
    final user = await _verifyAgentAndPersist(session, phone);
    await _biometric.setBiometricEnabled(true);
    if (securedPin != null && securedPin.isNotEmpty) {
      await _biometric.saveSecuredPin(securedPin);
    }
    return user;
  }

  /// 1. Vérifie strictement que le JWT porte le rôle `AGENT` (refuse clients & marchands).
  /// 2. Récupère le profil via `GET /auth/users/me` (nom, prénom, KYC, etc.).
  Future<UserProfileModel> _verifyAgentAndPersist(
    AuthSessionModel session,
    String phone,
  ) async {
    if (!JwtUtils.isAgentToken(session.accessToken)) {
      await _storage.clearSession();
      throw const AgentAccessDeniedException();
    }

    final user = await _remote.getCurrentUser(
      options: ApiClient.bearer(session.accessToken, session.tokenType),
    );

    final previousUserId = await _storage.getUserId();
    if (previousUserId != null &&
        previousUserId.isNotEmpty &&
        previousUserId != session.userId) {
      await _biometric.resetBiometrics();
    }

    await _storage.saveSession(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
      tokenType: session.tokenType,
      userId: session.userId,
      phone: phone,
      agentName: user.fullName,
      accessExpiresAt: session.accessTokenExpiresAt,
      refreshExpiresAt: session.refreshTokenExpiresAt,
    );
    unawaited(PushNotificationService.instance.subscribeToUserTopic(session.userId));
    return user;
  }

  @override
  Future<void> requestPinResetOtp({
    required String phone,
    required String channel,
  }) =>
      _remote.requestOtp(phone: phone, type: 'PIN_RESET', channel: channel);

  @override
  Future<String> verifyPinResetOtp({
    required String phone,
    required String code,
  }) =>
      _remote.verifyOtp(phone: phone, code: code, type: 'PIN_RESET');

  @override
  Future<void> resetPin({
    required String setupToken,
    required String pin,
    String? dateOfBirth,
  }) async {
    await _remote.setPin(
      setupToken: setupToken,
      pin: pin,
      pinConfirmation: pin,
      dateOfBirth: dateOfBirth,
    );
    if (await _biometric.isBiometricEnabled()) {
      await _biometric.saveSecuredPin(pin);
    }
  }

  @override
  Future<void> enableBiometric(String pin) async {
    await _biometric.saveSecuredPin(pin);
    await _biometric.setBiometricEnabled(true);
    unawaited(() async {
      try {
        final publicKey = await _biometric.getOrCreatePublicKey();
        await _remote.activateBiometric(pin: pin, biometricPublicKey: publicKey);
      } catch (e) {
        debugPrint('[AUTH] Sync clé biométrique non bloquante: $e');
      }
    }());
  }

  @override
  Future<void> declineBiometric() async {
    await _biometric.setBiometricEnabled(false);
    await _biometric.clearBiometricOptInPrompt();
  }

  @override
  Future<void> logout() async {
    try {
      final userId = await _storage.getUserId();
      unawaited(PushNotificationService.instance.unsubscribeFromUserTopic(userId));
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _remote.logout(refreshToken: refreshToken);
      }
    } catch (e) {
      debugPrint('[AUTH] Logout serveur non bloquant: $e');
    } finally {
      await _biometric.markVoluntaryLogout();
      await _storage.clearSession();
    }
  }
}
