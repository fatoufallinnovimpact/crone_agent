import 'package:equatable/equatable.dart';

import '../../../../core/config/app_config.dart';

/// Données renvoyées par POST /auth/login et POST /auth/login/biometric.
class AuthSessionModel extends Equatable {
  const AuthSessionModel({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.userId,
    required this.phone,
    this.accessTokenExpiresAt,
    this.refreshTokenExpiresAt,
    this.userType,
    this.roles = const [],
  });

  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final String userId;
  final String phone;
  final int? accessTokenExpiresAt;
  final int? refreshTokenExpiresAt;
  final String? userType;
  final List<String> roles;

  bool get isValid => accessToken.isNotEmpty;

  factory AuthSessionModel.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final roles = rawRoles is List
        ? rawRoles.map((e) => e.toString()).toList()
        : (json['role'] is String ? [json['role'] as String] : <String>[]);
    return AuthSessionModel(
      accessToken: json['accessToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
      tokenType: json['tokenType'] as String? ?? AppConfig.defaultTokenType,
      userId: json['userId']?.toString() ?? '',
      phone: json['phone'] as String? ?? '',
      accessTokenExpiresAt: json['accessTokenExpiresAt'] as int?,
      refreshTokenExpiresAt: json['refreshTokenExpiresAt'] as int?,
      userType: (json['userType'] ?? json['type'] ?? json['accountType'])
          ?.toString(),
      roles: roles,
    );
  }

  /// Extrait `data` de l'enveloppe standard `{ success, data, message }`.
  static AuthSessionModel? fromEnvelope(dynamic body) {
    if (body is Map<String, dynamic> && body['data'] is Map<String, dynamic>) {
      return AuthSessionModel.fromJson(body['data'] as Map<String, dynamic>);
    }
    return null;
  }

  @override
  List<Object?> get props => [accessToken, userId, phone];
}
