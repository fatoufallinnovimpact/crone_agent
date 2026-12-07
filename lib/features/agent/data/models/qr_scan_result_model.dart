import 'dart:convert';

import 'package:equatable/equatable.dart';

import '../../../../core/utils/formatters.dart';

/// Résultat du déchiffrement d'un QR code client (`POST /qr/scan?payload=...`
/// + fallback local `CRONE:v1:<token>:<sig>:<b64>`, identique à Crone Marchand).
class QrScanResultModel extends Equatable {
  const QrScanResultModel({
    required this.token,
    this.qrType = '',
    this.displayName,
    this.phone,
    this.phoneMasked,
  });

  final String token;
  final String qrType;
  final String? displayName;
  final String? phone;
  final String? phoneMasked;

  /// Numéro local 9 chiffres si non masqué et valide, sinon `null`.
  String? get unmaskedLocalPhone {
    if (phone == null || phone!.isEmpty || phone!.contains('*')) return null;
    final digits = phone!.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 9) return null;
    return Formatters.toLocalPhone(digits);
  }

  /// Extrait le token d'un payload `CRONE:v1:<token>:...` (même règle que Crone Marchand).
  static String extractTokenFromPayload(String raw) {
    final trimmed = raw.trim();
    if (RegExp(r'^(CRONE:)?v\d+:', caseSensitive: false).hasMatch(trimmed)) {
      final parts = trimmed.split(':');
      if (parts.length >= 3 && parts[0].toUpperCase() == 'CRONE') {
        return parts[2].trim();
      } else if (parts.length >= 2) {
        return parts[1].trim();
      }
    }
    return trimmed;
  }

  /// Déchiffrement local de secours du format `CRONE:v1:<token>:<sig>:<b64>`.
  static QrScanResultModel? fromLocalPayload(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    var token = extractTokenFromPayload(trimmed);
    var qrType = '';
    String? displayName;

    if (RegExp(r'^(CRONE:)?v\d+:', caseSensitive: false).hasMatch(trimmed)) {
      final parts = trimmed.split(':');
      String? b64Payload;
      if (parts.length >= 5 && parts[0].toUpperCase() == 'CRONE') {
        b64Payload = parts[4].trim();
      } else if (parts.length >= 4 && parts[0].toUpperCase() != 'CRONE') {
        b64Payload = parts[3].trim();
      }
      if (b64Payload != null && b64Payload.isNotEmpty) {
        try {
          final normalized = base64.normalize(b64Payload);
          final decoded = utf8.decode(base64.decode(normalized));
          final subParts = decoded.split('|');
          if (subParts.isNotEmpty) {
            qrType = subParts[0].trim().toUpperCase();
            if (subParts.length >= 3 && subParts[2].trim().isNotEmpty) {
              displayName = subParts[2].trim();
            }
          }
        } catch (_) {}
      }
    }

    if (token.isEmpty) return null;
    return QrScanResultModel(
      token: token,
      qrType: qrType,
      displayName: displayName,
    );
  }

  static QrScanResultModel? fromEnvelope(dynamic body, {String? fallbackRaw}) {
    if (body is! Map) return null;
    final map = Map<String, dynamic>.from(body);
    if (map['success'] == false) return null;
    final rawData = map['data'];
    if (rawData is! Map) return null;
    final data = Map<String, dynamic>.from(rawData);

    var token = (data['token'] ??
            data['qrToken'] ??
            data['code'] ??
            data['customerQr'] ??
            data['customerCode'] ??
            '')
        .toString()
        .trim();
    if (token.isEmpty && fallbackRaw != null) {
      token = extractTokenFromPayload(fallbackRaw);
    }
    if (token.isEmpty) return null;

    return QrScanResultModel(
      token: token,
      qrType: (data['qrType'] ?? data['type'] ?? '').toString().trim(),
      displayName: _extractDisplayName(data),
      phone: _extractPhone(data, const [
        'phone',
        'phoneNumber',
        'customerPhone',
        'beneficiaryPhone',
      ]),
      phoneMasked: _extractPhone(data, const [
        'phoneMasked',
        'maskedPhone',
      ]),
    );
  }

  static String? _extractDisplayName(Map<dynamic, dynamic> map) {
    for (final key in const [
      'displayName',
      'merchantDisplayName',
      'beneficiaryDisplayName',
      'fullName',
      'customerName',
      'ownerName',
      'name',
    ]) {
      final v = map[key]?.toString().trim();
      if (v != null && v.isNotEmpty && v != 'null') return v;
    }
    final first = (map['firstName'] ?? map['prenom'])?.toString().trim();
    final last = (map['lastName'] ?? map['nom'])?.toString().trim();
    final combined = [
      if (first != null && first.isNotEmpty && first != 'null') first,
      if (last != null && last.isNotEmpty && last != 'null') last,
    ].join(' ');
    if (combined.isNotEmpty) return combined;

    for (final nested in const ['user', 'customer', 'beneficiary', 'owner']) {
      if (map[nested] is Map) {
        final found = _extractDisplayName(map[nested] as Map);
        if (found != null) return found;
      }
    }
    return null;
  }

  static String? _extractPhone(Map<dynamic, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final v = map[key]?.toString().trim();
      if (v != null && v.isNotEmpty && v != 'null') return v;
    }
    for (final nested in const ['user', 'customer', 'beneficiary', 'owner']) {
      if (map[nested] is Map) {
        final found = _extractPhone(map[nested] as Map, keys);
        if (found != null) return found;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [token, qrType, displayName, phone, phoneMasked];
}
