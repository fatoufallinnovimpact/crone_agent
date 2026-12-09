import 'dart:convert';

/// Décodage JWT & vérification stricte du rôle Agent.
class JwtUtils {
  JwtUtils._();

  static const String _roleAgent = 'AGENT';
  static const String _roleAgentPrefixed = 'ROLE_AGENT';

  static Map<String, dynamic>? decodePayload(String? token) {
    if (token == null || token.isEmpty) return null;
    try {
      final parts = token.split('.');
      if (parts.length < 2) return null;
      var payload = parts[1];
      while (payload.length % 4 != 0) {
        payload += '=';
      }
      final bytes = base64Url.decode(payload);
      final decoded = jsonDecode(utf8.decode(bytes));
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  /// Retourne `true` UNIQUEMENT si le token JWT porte le rôle `AGENT`.
  /// Tout compte particulier / client ou marchand sans rôle `AGENT` est refusé.
  static bool isAgentToken(String? token) {
    final payload = decodePayload(token);
    if (payload == null) return false;

    final rawRoles = payload['roles'] ?? payload['authorities'];
    if (rawRoles is List) {
      final upper = rawRoles.map((r) => r.toString().toUpperCase()).toList();
      if (upper.any((r) => r == _roleAgent || r == _roleAgentPrefixed)) {
        return true;
      }
    }

    final singleRole = (payload['role'] ??
            payload['userRole'] ??
            payload['userType'] ??
            payload['user_type'] ??
            payload['accountType'])
        ?.toString()
        .toUpperCase();
    return singleRole == _roleAgent || singleRole == _roleAgentPrefixed;
  }

  /// Indique si le JWT est expiré ou expire dans moins de [margin].
  static bool isExpiredOrExpiringSoon(
    String? token, {
    Duration margin = const Duration(minutes: 2),
  }) {
    final payload = decodePayload(token);
    if (payload == null) return true;
    final exp = payload['exp'];
    if (exp is! int) return false;
    final expiresAt = DateTime.fromMillisecondsSinceEpoch(exp * 1000, isUtc: true);
    return DateTime.now().toUtc().add(margin).isAfter(expiresAt);
  }
}
