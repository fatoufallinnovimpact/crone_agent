import 'package:equatable/equatable.dart';

/// Profil agent renvoyé par `GET /agents/me`.
class AgentProfileModel extends Equatable {
  const AgentProfileModel({
    required this.id,
    required this.agentCode,
    required this.commercialName,
    this.city,
    this.region,
    this.commissionRateBps = 0,
    this.isActive = true,
    this.balance,
  });

  final String id;
  final String agentCode;
  final String commercialName;
  final String? city;
  final String? region;

  /// Taux de commission en points de base (100 bps = 1%).
  final int commissionRateBps;
  final bool isActive;
  final num? balance;

  static const double _bpsDivisor = 100.0;

  double get commissionRatePercent => commissionRateBps / _bpsDivisor;

  String get formattedCommissionRate {
    final pct = commissionRatePercent;
    if (pct == pct.roundToDouble()) {
      return '${pct.toInt()} %';
    }
    return '${pct.toStringAsFixed(2).replaceAll('.', ',')} %';
  }

  String get locationLabel {
    final parts = [city, region]
        .where((e) => e != null && e.trim().isNotEmpty)
        .cast<String>()
        .toList();
    return parts.join(', ');
  }

  factory AgentProfileModel.fromJson(Map<String, dynamic> json) {
    final rawBps = json['commissionRateBps'];
    final bps = rawBps is int
        ? rawBps
        : int.tryParse(rawBps?.toString() ?? '') ?? 0;

    return AgentProfileModel(
      id: (json['id'] ?? json['agentId'] ?? '').toString(),
      agentCode: (json['agentCode'] ?? json['code'] ?? '').toString(),
      commercialName: (json['commercialName'] ?? '').toString(),
      city: json['city']?.toString(),
      region: json['region']?.toString(),
      commissionRateBps: bps,
      isActive: json['isActive'] as bool? ?? true,
      balance: _num(json['balance'] ?? json['floatBalance'] ?? json['walletBalance']),
    );
  }

  static AgentProfileModel? fromEnvelope(dynamic body) {
    if (body is Map<String, dynamic>) {
      final data = body['data'];
      if (data is Map<String, dynamic>) return AgentProfileModel.fromJson(data);
      return AgentProfileModel.fromJson(body);
    }
    return null;
  }

  static num? _num(dynamic v) => v is num ? v : num.tryParse(v?.toString() ?? '');

  @override
  List<Object?> get props => [
        id,
        agentCode,
        commercialName,
        city,
        region,
        commissionRateBps,
        isActive,
        balance,
      ];
}
