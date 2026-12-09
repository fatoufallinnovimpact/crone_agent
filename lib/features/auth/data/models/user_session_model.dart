import 'package:equatable/equatable.dart';

/// Modèle d'un appareil / session connecté (`GET /auth/users/me/sessions`).
/// Aligné sur le modèle et le nommage de Crone Marchand.
class UserSessionModel extends Equatable {
  const UserSessionModel({
    required this.id,
    this.deviceInfo,
    this.deviceName,
    this.deviceModel,
    this.os,
    this.platform,
    this.ipAddress,
    this.location,
    this.userAgent,
    this.authChannel,
    this.isCurrent = false,
    this.createdAt,
    this.lastActiveAt,
  });

  final String id;
  final String? deviceInfo;
  final String? deviceName;
  final String? deviceModel;
  final String? os;
  final String? platform;
  final String? ipAddress;
  final String? location;
  final String? userAgent;
  final String? authChannel;
  final bool isCurrent;
  final DateTime? createdAt;
  final DateTime? lastActiveAt;

  /// Nom lisible de l'appareil (même logique que Crone Marchand).
  String get displayName {
    if (deviceInfo != null && deviceInfo!.trim().isNotEmpty) {
      return deviceInfo!.trim();
    }
    if (deviceName != null && deviceName!.trim().isNotEmpty) {
      return deviceName!.trim();
    }
    if (userAgent != null && userAgent!.isNotEmpty) {
      final ua = userAgent!;
      if (ua.contains('Dart/')) {
        return 'Application Mobile';
      } else if (ua.contains('iPhone') || ua.contains('iPad')) {
        return 'iPhone (iOS)';
      } else if (ua.contains('Android')) {
        return 'Appareil Android';
      } else if (ua.contains('Macintosh') || ua.contains('Mac OS')) {
        return 'Mac (Navigateur Web)';
      } else if (ua.contains('Windows')) {
        return 'Windows (Navigateur Web)';
      } else if (ua.contains('Linux')) {
        return 'Linux (Navigateur Web)';
      }
    }
    if (authChannel == 'MOBILE') return 'Application Mobile';
    if (authChannel == 'WEB') return 'Navigateur Web';
    if (os != null && os!.isNotEmpty) return os!;
    return 'Appareil';
  }

  /// Indique si la session provient d'un navigateur web.
  bool get isWeb {
    return authChannel == 'WEB' ||
        ((userAgent?.contains('Mozilla') ?? false) &&
            !(deviceInfo?.toLowerCase().contains('mobile') ?? false) &&
            !(userAgent?.toLowerCase().contains('mobile') ?? false));
  }

  /// Information système affichée dans le modal de détail.
  String get systemInfo {
    if (deviceInfo != null && deviceInfo!.contains('—')) {
      return deviceInfo!.split('—').last.trim();
    }
    if (os != null && os!.trim().isNotEmpty) return os!.trim();
    if (authChannel != null && authChannel!.trim().isNotEmpty) {
      return authChannel!.trim();
    }
    if (deviceInfo != null && deviceInfo!.trim().isNotEmpty) {
      return deviceInfo!.trim();
    }
    return 'Application Mobile';
  }

  /// Formate le jour, la date et l'heure (ex: "Mardi 1 déc. 2026 · 17:35").
  String formattedDayAndDate({String locale = 'fr'}) {
    final dt = (lastActiveAt ?? createdAt)?.toLocal();
    if (dt == null) return '—';

    final isEn = locale.toLowerCase().startsWith('en');
    const daysFr = [
      '',
      'Lundi',
      'Mardi',
      'Mercredi',
      'Jeudi',
      'Vendredi',
      'Samedi',
      'Dimanche',
    ];
    const monthsFr = [
      '',
      'jan.',
      'fév.',
      'mar.',
      'avr.',
      'mai',
      'juin',
      'juil.',
      'août',
      'sep.',
      'oct.',
      'nov.',
      'déc.',
    ];
    const daysEn = [
      '',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const monthsEn = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    final dayName = isEn ? daysEn[dt.weekday] : daysFr[dt.weekday];
    final monthName = isEn ? monthsEn[dt.month] : monthsFr[dt.month];
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');

    return isEn
        ? '$dayName, $monthName ${dt.day}, ${dt.year} · $hh:$mm'
        : '$dayName ${dt.day} $monthName ${dt.year} · $hh:$mm';
  }

  factory UserSessionModel.fromJson(Map<String, dynamic> json) {
    final city = json['city']?.toString();
    final country = json['country']?.toString();
    final loc = json['location']?.toString() ??
        ((city != null && country != null)
            ? '$city, $country'
            : (city ?? country));

    final rawDeviceInfo = json['deviceInfo']?.toString();
    final rawDeviceName = (json['deviceName'] ??
            json['deviceModel'] ??
            json['model'] ??
            json['device'] ??
            rawDeviceInfo)
        ?.toString();

    return UserSessionModel(
      id: (json['id'] ?? json['sessionId'] ?? json['uuid'] ?? json['jti'] ?? '')
          .toString(),
      deviceInfo: rawDeviceInfo,
      deviceName: rawDeviceName,
      deviceModel: json['deviceModel']?.toString(),
      os: (json['os'] ??
              json['deviceOs'] ??
              json['platform'] ??
              json['osVersion'])
          ?.toString(),
      platform: json['platform']?.toString(),
      ipAddress: (json['ipAddress'] ?? json['ip'])?.toString(),
      location: loc,
      userAgent: (json['userAgent'] ?? json['client'])?.toString(),
      authChannel: json['authChannel']?.toString(),
      isCurrent: json['isCurrent'] as bool? ??
          json['current'] as bool? ??
          json['isCurrentSession'] as bool? ??
          false,
      createdAt: _date(
        json['createdAt'] ?? json['created_at'] ?? json['connectedAt'],
      ),
      lastActiveAt: _date(
        json['lastUsedAt'] ??
            json['last_used_at'] ??
            json['lastActiveAt'] ??
            json['last_active_at'] ??
            json['lastActivityAt'] ??
            json['lastLoginAt'] ??
            json['updatedAt'],
      ),
    );
  }

  static List<UserSessionModel> listFromEnvelope(dynamic body) {
    dynamic raw = body is Map<String, dynamic> ? body['data'] : body;
    if (raw is Map<String, dynamic>) {
      raw = raw['content'] ?? raw['items'] ?? raw['sessions'];
    }
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(UserSessionModel.fromJson)
          .toList();
    }
    return const [];
  }

  static DateTime? _date(dynamic v) {
    if (v is String && v.isNotEmpty) return DateTime.tryParse(v);
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    return null;
  }

  @override
  List<Object?> get props => [id, deviceInfo, deviceName, ipAddress, isCurrent];
}
