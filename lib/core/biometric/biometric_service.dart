import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:pointycastle/export.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../constants/storage_keys.dart';
import '../storage/session_storage.dart';
import 'biometric_crypto_helper.dart';

export 'package:local_auth/local_auth.dart' show BiometricType;

/// Couche appareil de la biométrie (même logique que Crone Marchand) :
/// - invite Face ID / empreinte (local_auth)
/// - paire de clés ECDSA P-256 du device (clé privée dans le Keychain/Keystore)
/// - signature du challenge serveur
/// - état local d'activation / opt-in
class BiometricService {
  BiometricService({
    required this._storage,
    LocalAuthentication? localAuth,
  }) : _localAuth = localAuth ?? LocalAuthentication();

  final SessionStorage _storage;
  final LocalAuthentication _localAuth;

  bool _isAuthInProgress = false;
  int _authSessionToken = 0;

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  // ── Matériel ─────────────────────────────────────────────────────────────
  Future<bool> canCheckBiometrics() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      return canCheck || isSupported;
    } catch (e) {
      debugPrint('[BIOMETRIC] Vérification matérielle impossible: $e');
      return false;
    }
  }

  Future<BiometricType?> getPrimaryBiometricType() async {
    try {
      final available = await _localAuth.getAvailableBiometrics();
      if (available.contains(BiometricType.face)) return BiometricType.face;
      if (available.contains(BiometricType.fingerprint)) {
        return BiometricType.fingerprint;
      }
      if (available.contains(BiometricType.iris)) return BiometricType.iris;
      return available.isNotEmpty ? available.first : null;
    } catch (_) {
      return null;
    }
  }

  // ── Invite système ───────────────────────────────────────────────────────
  Future<void> stopAuthentication() async {
    _authSessionToken++;
    _isAuthInProgress = false;
    try {
      await _localAuth.stopAuthentication();
    } catch (_) {}
  }

  /// Affiche le dialogue système Face ID / empreinte (un seul à la fois).
  Future<bool> authenticateLocally({required String reason}) async {
    if (_isAuthInProgress) return false;
    _isAuthInProgress = true;
    final token = ++_authSessionToken;
    try {
      await Future.delayed(AppConfig.biometricPromptDelay);
      if (token != _authSessionToken) return false;
      final ok = await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: false,
          useErrorDialogs: true,
          biometricOnly: false,
        ),
      );
      return token == _authSessionToken && ok;
    } catch (e) {
      debugPrint('[BIOMETRIC] Erreur authentification locale: $e');
      return false;
    } finally {
      if (token == _authSessionToken) _isAuthInProgress = false;
    }
  }

  // ── Clés ECDSA P-256 ─────────────────────────────────────────────────────
  Future<String> getOrCreatePublicKey({bool forceNew = false}) async {
    final prefs = await _prefs;
    final savedPub = prefs.getString(StorageKeys.bioPublicKey);
    final savedPriv = await _storage.readSecure(StorageKeys.bioPrivateKey);

    if (!forceNew &&
        savedPub != null &&
        savedPriv != null &&
        savedPub.length == AppConfig.biometricPublicKeyLength &&
        BiometricCryptoHelper.decodePrivateKeyFromBase64(savedPriv) != null) {
      return savedPub;
    }

    final pair = BiometricCryptoHelper.generateEcKeyPair();
    final pub = BiometricCryptoHelper.encodePublicKeyToX509Base64(
      pair.publicKey as ECPublicKey,
    );
    final priv = BiometricCryptoHelper.encodePrivateKeyToBase64(
      pair.privateKey as ECPrivateKey,
    );
    await prefs.setString(StorageKeys.bioPublicKey, pub);
    await _storage.writeSecure(StorageKeys.bioPrivateKey, priv);
    return pub;
  }

  Future<String?> signChallenge(String challenge) async {
    final privBase64 = await _storage.readSecure(StorageKeys.bioPrivateKey);
    if (privBase64 == null || privBase64.isEmpty) return null;
    final priv = BiometricCryptoHelper.decodePrivateKeyFromBase64(privBase64);
    if (priv == null) return null;
    return BiometricCryptoHelper.signChallengeBase64(
      challenge: challenge,
      privateKey: priv,
    );
  }

  // ── PIN sécurisé (fallback serveur) ──────────────────────────────────────
  Future<void> saveSecuredPin(String pin) =>
      _storage.writeSecure(StorageKeys.bioPin, pin);
  Future<String?> getSecuredPin() => _storage.readSecure(StorageKeys.bioPin);

  // ── État d'activation ────────────────────────────────────────────────────
  Future<bool> isBiometricEnabled() async =>
      (await _prefs).getBool(StorageKeys.bioEnabled) ?? false;

  Future<bool> hasBiometricCredentials() async {
    final prefs = await _prefs;
    final hasPub = prefs.getString(StorageKeys.bioPublicKey)?.isNotEmpty ?? false;
    final hasPriv =
        (await _storage.readSecure(StorageKeys.bioPrivateKey))?.isNotEmpty ??
            false;
    final hasPin = (await getSecuredPin())?.isNotEmpty ?? false;
    return (hasPub && hasPriv) || hasPin;
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await _prefs;
    await prefs.setBool(StorageKeys.bioEnabled, enabled);
    if (enabled) {
      await prefs.remove(StorageKeys.bioPendingPrompt);
    } else {
      await _storage.deleteSecure(StorageKeys.bioPin);
    }
  }

  /// Proposer l'opt-in : 1ʳᵉ connexion PIN ou retour après déconnexion volontaire.
  Future<bool> shouldPromptBiometricOptIn() async {
    final prefs = await _prefs;
    if (prefs.getBool(StorageKeys.bioPendingPrompt) ?? false) return true;
    final configured = prefs.containsKey(StorageKeys.bioEnabled);
    final enabled = prefs.getBool(StorageKeys.bioEnabled) ?? false;
    return !enabled && !configured;
  }

  Future<void> clearBiometricOptInPrompt() async =>
      (await _prefs).remove(StorageKeys.bioPendingPrompt);

  /// Déconnexion volontaire : on purge les clés et on redemandera l'opt-in.
  Future<void> markVoluntaryLogout() async {
    await stopAuthentication();
    final prefs = await _prefs;
    await prefs.remove(StorageKeys.bioPublicKey);
    await _storage.deleteSecure(StorageKeys.bioPrivateKey);
    await _storage.deleteSecure(StorageKeys.bioPin);
    await prefs.setBool(StorageKeys.bioEnabled, false);
    await prefs.setBool(StorageKeys.bioPendingPrompt, true);
  }

  Future<void> resetBiometrics() async {
    final prefs = await _prefs;
    await prefs.remove(StorageKeys.bioPublicKey);
    await prefs.remove(StorageKeys.bioEnabled);
    await prefs.remove(StorageKeys.bioPendingPrompt);
    await _storage.deleteSecure(StorageKeys.bioPrivateKey);
    await _storage.deleteSecure(StorageKeys.bioPin);
  }
}
