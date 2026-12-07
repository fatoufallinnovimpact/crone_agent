import 'package:equatable/equatable.dart';

/// Modèle renvoyé par `GET /accounts/me` et `GET /accounts/{accountId}`.
class AgentAccountModel extends Equatable {
  const AgentAccountModel({
    required this.id,
    required this.accountNumber,
    required this.accountType,
    required this.status,
    required this.currency,
    required this.isPrimary,
    required this.balance,
    required this.availableBalance,
    this.productCode,
    this.conditionedBalance = 0,
    this.reservedBalance = 0,
  });

  final String id;
  final String accountNumber;
  final String accountType;
  final String status;
  final String currency;
  final String? productCode;
  final bool isPrimary;
  final num balance;
  final num availableBalance;
  final num conditionedBalance;
  final num reservedBalance;

  factory AgentAccountModel.fromJson(Map<String, dynamic> json) {
    return AgentAccountModel(
      id: json['id']?.toString() ?? '',
      accountNumber: json['accountNumber']?.toString() ?? '',
      accountType: json['accountType']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      currency: json['currency']?.toString() ?? '',
      productCode: json['productCode']?.toString(),
      isPrimary: json['isPrimary'] as bool? ?? false,
      balance: _num(json['balance']),
      availableBalance: _num(json['availableBalance']),
      conditionedBalance: _num(json['conditionedBalance']),
      reservedBalance: _num(json['reservedBalance']),
    );
  }

  static AgentAccountModel? fromEnvelope(dynamic body) {
    if (body is Map<String, dynamic> && body['data'] is Map<String, dynamic>) {
      return AgentAccountModel.fromJson(body['data'] as Map<String, dynamic>);
    }
    return null;
  }

  static List<AgentAccountModel> listFromEnvelope(dynamic body) {
    final dynamic raw = body is Map<String, dynamic> ? body['data'] : body;
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(AgentAccountModel.fromJson)
          .toList();
    }
    return const [];
  }

  static num _num(dynamic v) =>
      v is num ? v : (num.tryParse(v?.toString() ?? '') ?? 0);

  @override
  List<Object?> get props => [
        id,
        accountNumber,
        accountType,
        status,
        currency,
        isPrimary,
        balance,
        availableBalance,
        conditionedBalance,
        reservedBalance,
      ];
}
