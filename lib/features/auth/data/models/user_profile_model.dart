import 'package:equatable/equatable.dart';

/// Modèle renvoyé par `GET /auth/users/me`.
class UserProfileModel extends Equatable {
  const UserProfileModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.phone,
    this.email,
    this.gender,
    this.dateOfBirth,
    this.address,
    this.status,
    this.kycLevel,
    this.kycStatus,
    this.preferredLanguage,
    this.country,
    this.roles = const [],
    this.hasAvatar = false,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String? phone;
  final String? email;
  final String? gender;
  final String? dateOfBirth;
  final String? address;
  final String? status;
  final String? kycLevel;
  final String? kycStatus;
  final String? preferredLanguage;
  final String? country;
  final List<String> roles;
  final bool hasAvatar;

  static const String _kycVerified = 'VERIFIED';
  static const String _kycApproved = 'APPROVED';

  String get fullName => '$firstName $lastName'.trim();

  bool get isVerified {
    final upper = kycStatus?.toUpperCase() ?? '';
    return upper == _kycVerified || upper == _kycApproved;
  }

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final parsedRoles = rawRoles is List
        ? rawRoles
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];

    return UserProfileModel(
      id: json['id']?.toString() ?? '',
      firstName: json['firstName']?.toString().trim() ?? '',
      lastName: json['lastName']?.toString().trim() ?? '',
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      gender: json['gender']?.toString(),
      dateOfBirth: json['dateOfBirth']?.toString(),
      address: json['address']?.toString(),
      status: json['status']?.toString(),
      kycLevel: json['kycLevel']?.toString(),
      kycStatus: json['kycStatus']?.toString(),
      preferredLanguage: json['preferredLanguage']?.toString(),
      country: json['country']?.toString(),
      roles: parsedRoles,
      hasAvatar: json['hasAvatar'] as bool? ?? false,
    );
  }

  static UserProfileModel? fromEnvelope(dynamic body) {
    if (body is Map<String, dynamic>) {
      final data = body['data'];
      if (data is Map<String, dynamic>) return UserProfileModel.fromJson(data);
      return UserProfileModel.fromJson(body);
    }
    return null;
  }

  @override
  List<Object?> get props => [
        id,
        firstName,
        lastName,
        phone,
        email,
        gender,
        dateOfBirth,
        address,
        status,
        kycLevel,
        kycStatus,
        preferredLanguage,
        country,
        hasAvatar,
      ];
}
