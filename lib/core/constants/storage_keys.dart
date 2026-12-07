/// Clés de stockage local (SharedPreferences / SecureStorage).
class StorageKeys {
  StorageKeys._();

  // Session (secure)
  static const String accessToken = 'access_token';
  static const String refreshToken = 'refresh_token';
  static const String tokenType = 'token_type';

  // Session (prefs)
  static const String loggedIn = 'is_logged_in';
  static const String userId = 'user_id';
  static const String phone = 'user_phone';
  static const String dialCode = 'user_dial_code';
  static const String agentName = 'agent_name';
  static const String accessExpiresAt = 'access_expires_at';
  static const String refreshExpiresAt = 'refresh_expires_at';

  // Biométrie
  static const String bioPublicKey = 'biometric_public_key';
  static const String bioPrivateKey = 'biometric_private_key'; // secure
  static const String bioPin = 'biometric_secured_pin'; // secure
  static const String bioEnabled = 'biometric_enabled';
  static const String bioPendingPrompt = 'biometric_pending_opt_in_prompt';
}
