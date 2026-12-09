import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../constants/storage_keys.dart';

/// Persistance de la session agent.
/// Les secrets (tokens, PIN biométrique, clé privée) vont dans le Keychain /
/// Keystore ; le reste dans SharedPreferences.
class SessionStorage {
  SessionStorage({FlutterSecureStorage? secureStorage})
      : _secure = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _secure;
  String? _memAccessToken;
  String? _memTokenType;

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  // ── Secure helpers ───────────────────────────────────────────────────────
  Future<String?> readSecure(String key) => _secure.read(key: key);
  Future<void> writeSecure(String key, String value) =>
      _secure.write(key: key, value: value);
  Future<void> deleteSecure(String key) => _secure.delete(key: key);

  // ── Session ──────────────────────────────────────────────────────────────
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required String tokenType,
    required String userId,
    required String phone,
    String? agentName,
    int? accessExpiresAt,
    int? refreshExpiresAt,
  }) async {
    final prefs = await _prefs;
    final previousUserId = prefs.getString(StorageKeys.userId);
    if (previousUserId != null &&
        previousUserId.isNotEmpty &&
        previousUserId != userId) {
      await prefs.remove(StorageKeys.agentName);
    }

    await writeSecure(StorageKeys.accessToken, accessToken);
    await writeSecure(StorageKeys.refreshToken, refreshToken);
    await writeSecure(StorageKeys.tokenType, tokenType);
    _memAccessToken = accessToken;
    _memTokenType = tokenType;

    await prefs.setBool(StorageKeys.loggedIn, true);
    await prefs.setString(StorageKeys.userId, userId);
    await prefs.setString(StorageKeys.phone, phone);
    await prefs.setString(StorageKeys.dialCode, AppConfig.dialCode);
    if (agentName != null && agentName.isNotEmpty) {
      await prefs.setString(StorageKeys.agentName, agentName);
    }
    if (accessExpiresAt != null) {
      await prefs.setInt(StorageKeys.accessExpiresAt, accessExpiresAt);
    }
    if (refreshExpiresAt != null) {
      await prefs.setInt(StorageKeys.refreshExpiresAt, refreshExpiresAt);
    }
  }

  Future<void> savePhone(String phone) async {
    final prefs = await _prefs;
    await prefs.setString(StorageKeys.phone, phone);
    await prefs.setString(StorageKeys.dialCode, AppConfig.dialCode);
  }

  Future<void> saveAgentName(String name) async {
    if (name.isEmpty) return;
    final prefs = await _prefs;
    await prefs.setString(StorageKeys.agentName, name);
  }

  Future<bool> isLoggedIn() async {
    final prefs = await _prefs;
    final token = await getAccessToken();
    return (prefs.getBool(StorageKeys.loggedIn) ?? false) &&
        token != null &&
        token.isNotEmpty;
  }

  Future<String?> getAccessToken() async {
    if (_memAccessToken != null && _memAccessToken!.isNotEmpty) {
      return _memAccessToken;
    }
    _memAccessToken = await readSecure(StorageKeys.accessToken);
    return _memAccessToken;
  }

  Future<String?> getRefreshToken() => readSecure(StorageKeys.refreshToken);

  Future<String> getTokenType() async {
    if (_memTokenType != null && _memTokenType!.isNotEmpty) {
      return _memTokenType!;
    }
    _memTokenType =
        await readSecure(StorageKeys.tokenType) ?? AppConfig.defaultTokenType;
    return _memTokenType!;
  }

  Future<String?> getPhone() async => (await _prefs).getString(StorageKeys.phone);
  Future<String?> getUserId() async =>
      (await _prefs).getString(StorageKeys.userId);
  Future<String?> getAgentName() async =>
      (await _prefs).getString(StorageKeys.agentName);

  /// Déconnexion : on conserve le numéro et le nom pour la reconnexion PIN.
  Future<void> clearSession({bool keepPhone = true}) async {
    final prefs = await _prefs;
    _memAccessToken = null;
    _memTokenType = null;
    await deleteSecure(StorageKeys.accessToken);
    await deleteSecure(StorageKeys.refreshToken);
    await deleteSecure(StorageKeys.tokenType);
    await prefs.remove(StorageKeys.loggedIn);
    await prefs.remove(StorageKeys.accessExpiresAt);
    await prefs.remove(StorageKeys.refreshExpiresAt);
    if (!keepPhone) {
      await prefs.remove(StorageKeys.phone);
      await prefs.remove(StorageKeys.dialCode);
      await prefs.remove(StorageKeys.agentName);
      await prefs.remove(StorageKeys.userId);
    }
  }
}
