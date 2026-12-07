import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/biometric/biometric_service.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../../core/utils/jwt_utils.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/auth_session_model.dart';
import '../models/user_profile_model.dart';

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

  Future<UserProfileModel> loginWithPin({
    required String phone,
    required String pin,
  });

  Future<UserProfileModel> loginWithBiometric({
    required String phone,
    required String reason,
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
    return user;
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
    await _biometric.markVoluntaryLogout();
    await _storage.clearSession();
  }
}
