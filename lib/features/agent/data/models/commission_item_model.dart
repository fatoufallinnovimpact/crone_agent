import 'package:equatable/equatable.dart';

/// Élément renvoyé par `GET /agents/me/commissions?from=...&to=...`.
class CommissionItemModel extends Equatable {
  const CommissionItemModel({
    required this.id,
    required this.transactionId,
    required this.baseAmount,
    required this.commissionAmount,
    required this.commissionRateBps,
    this.createdAt,
    this.settledAt,
  });

  final String id;
  final String transactionId;
  final num baseAmount;
  final num commissionAmount;
  final int commissionRateBps;
  final DateTime? createdAt;
  final DateTime? settledAt;

  bool get isSettled => settledAt != null;

  static const double _bpsDivisor = 100.0;

  String get formattedRate {
    final pct = commissionRateBps / _bpsDivisor;
    if (pct == pct.roundToDouble()) return '${pct.toInt()} %';
    return '${pct.toStringAsFixed(2).replaceAll('.', ',')} %';
  }

  factory CommissionItemModel.fromJson(Map<String, dynamic> json) {
    return CommissionItemModel(
      id: json['id']?.toString() ?? '',
      transactionId: json['transactionId']?.toString() ?? '',
      baseAmount: _num(json['baseAmount']),
      commissionAmount: _num(json['commissionAmount']),
      commissionRateBps: _int(json['commissionRateBps']),
      createdAt: _date(json['createdAt']),
      settledAt: _date(json['settledAt']),
    );
  }

  static List<CommissionItemModel> listFromEnvelope(dynamic body) {
    final dynamic raw = body is Map<String, dynamic> ? body['data'] : body;
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CommissionItemModel.fromJson)
          .toList();
    }
    return const [];
  }

  static num _num(dynamic v) =>
      v is num ? v : (num.tryParse(v?.toString() ?? '') ?? 0);
  static int _int(dynamic v) =>
      v is int ? v : (int.tryParse(v?.toString() ?? '') ?? 0);
  static DateTime? _date(dynamic v) =>
      v is String && v.isNotEmpty ? DateTime.tryParse(v) : null;

  @override
  List<Object?> get props => [
        id,
        transactionId,
        baseAmount,
        commissionAmount,
        commissionRateBps,
        createdAt,
        settledAt,
      ];
}
