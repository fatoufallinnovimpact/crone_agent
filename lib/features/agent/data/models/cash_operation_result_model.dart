import 'package:equatable/equatable.dart';

/// Réponse de `POST /agents/cash-in` et `POST /agents/cash-out`.
class CashOperationResultModel extends Equatable {
  const CashOperationResultModel({
    required this.id,
    required this.functionalReference,
    required this.transactionType,
    required this.status,
    required this.amount,
    required this.feeAmount,
    required this.totalAmount,
    required this.currency,
    this.message,
    this.description,
    this.counterpartyName,
    this.counterpartyPhone,
    this.createdAt,
    this.completedAt,
  });

  final String id;
  final String functionalReference;
  final String transactionType;
  final String status;
  final num amount;
  final num feeAmount;
  final num totalAmount;
  final String currency;
  final String? message;
  final String? description;
  final String? counterpartyName;
  final String? counterpartyPhone;
  final DateTime? createdAt;
  final DateTime? completedAt;

  factory CashOperationResultModel.fromJson(
    Map<String, dynamic> json, {
    String? envelopeMessage,
  }) {
    return CashOperationResultModel(
      id: json['id']?.toString() ?? '',
      functionalReference: json['functionalReference']?.toString() ?? '',
      transactionType: json['transactionType']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      amount: _num(json['amount']),
      feeAmount: _num(json['feeAmount']),
      totalAmount: _num(json['totalAmount']),
      currency: json['currency']?.toString() ?? '',
      message: envelopeMessage,
      description: json['description']?.toString(),
      counterpartyName: json['counterpartyName']?.toString(),
      counterpartyPhone: json['counterpartyPhone']?.toString(),
      createdAt: _date(json['createdAt']),
      completedAt: _date(json['completedAt']),
    );
  }

  static CashOperationResultModel? fromEnvelope(dynamic body) {
    if (body is Map<String, dynamic> && body['data'] is Map<String, dynamic>) {
      return CashOperationResultModel.fromJson(
        body['data'] as Map<String, dynamic>,
        envelopeMessage: body['message']?.toString(),
      );
    }
    return null;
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
      ];
}
