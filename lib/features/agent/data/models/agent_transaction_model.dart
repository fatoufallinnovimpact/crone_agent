import 'package:equatable/equatable.dart';

/// Modèle renvoyé par `GET /transactions` et `GET /transactions/{transactionId}`.
class AgentTransactionModel extends Equatable {
  const AgentTransactionModel({
    required this.id,
    required this.functionalReference,
    required this.transactionType,
    required this.status,
    required this.amount,
    required this.feeAmount,
    required this.totalAmount,
    required this.currency,
    this.channel,
    this.description,
    this.fromAccountNumber,
    this.toAccountNumber,
    this.counterpartyName,
    this.counterpartyPhone,
    this.createdAt,
    this.completedAt,
  });

  final String id;
  final String functionalReference;
  final String transactionType;
  final String status;
  final String? channel;
  final num amount;
  final num feeAmount;
  final num totalAmount;
  final String currency;
  final String? description;
  final String? fromAccountNumber;
  final String? toAccountNumber;
  final String? counterpartyName;
  final String? counterpartyPhone;
  final DateTime? createdAt;
  final DateTime? completedAt;

  bool get isCashIn => transactionType.toUpperCase().contains('CASH_IN');
  bool get isCashOut => transactionType.toUpperCase().contains('CASH_OUT');
  bool get isCompleted => status.toUpperCase() == 'COMPLETED';

  DateTime? get effectiveDate => completedAt ?? createdAt;

  factory AgentTransactionModel.fromJson(Map<String, dynamic> json) {
    return AgentTransactionModel(
      id: json['id']?.toString() ?? '',
      functionalReference: json['functionalReference']?.toString() ?? '',
      transactionType: json['transactionType']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      channel: json['channel']?.toString(),
      amount: _num(json['amount']),
      feeAmount: _num(json['feeAmount']),
      totalAmount: _num(json['totalAmount']),
      currency: json['currency']?.toString() ?? '',
      description: json['description']?.toString(),
      fromAccountNumber: json['fromAccountNumber']?.toString(),
      toAccountNumber: json['toAccountNumber']?.toString(),
      counterpartyName: json['counterpartyName']?.toString(),
      counterpartyPhone: json['counterpartyPhone']?.toString(),
      createdAt: _date(json['createdAt']),
      completedAt: _date(json['completedAt']),
    );
  }

  static AgentTransactionModel? fromEnvelope(dynamic body) {
    if (body is Map<String, dynamic>) {
      final data = body['data'];
      if (data is Map<String, dynamic>) {
        return AgentTransactionModel.fromJson(data);
      }
      if (body['id'] != null) return AgentTransactionModel.fromJson(body);
    }
    return null;
  }

  static List<AgentTransactionModel> listFromEnvelope(dynamic body) {
    dynamic raw = body is Map<String, dynamic> ? body['data'] : body;
    if (raw is Map<String, dynamic>) {
      raw = raw['content'] ?? raw['items'] ?? raw['transactions'];
    }
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(AgentTransactionModel.fromJson)
          .toList();
    }
    return const [];
  }

  static num _num(dynamic v) =>
      v is num ? v : (num.tryParse(v?.toString() ?? '') ?? 0);
  static DateTime? _date(dynamic v) =>
      v is String && v.isNotEmpty ? DateTime.tryParse(v) : null;

  @override
  List<Object?> get props => [
        id,
        functionalReference,
        transactionType,
        status,
        amount,
        feeAmount,
        totalAmount,
        counterpartyName,
        counterpartyPhone,
        createdAt,
      ];
}
