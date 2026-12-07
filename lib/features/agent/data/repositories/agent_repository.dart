import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/utils/formatters.dart';
import '../datasources/agent_remote_data_source.dart';
import '../models/agent_account_model.dart';
import '../models/agent_profile_model.dart';
import '../models/agent_transaction_model.dart';
import '../models/cash_operation_result_model.dart';
import '../models/cash_operation_type.dart';
import '../models/commission_item_model.dart';
import '../models/commission_period.dart';
import '../models/qr_scan_result_model.dart';

abstract class AgentRepository {
  Future<AgentProfileModel> getProfile({Options? options});

  Future<List<AgentAccountModel>> getAccounts();

  Future<AgentAccountModel> getAccountDetail(String accountId);

  Future<List<CommissionItemModel>> getCommissions(CommissionPeriod period);

  Future<List<AgentTransactionModel>> getTransactions({
    int page = 0,
    int size = AppConfig.transactionsPageSize,
    CommissionPeriod? period,
  });

  Future<AgentTransactionModel> getTransactionDetail(String transactionId);

  Future<Uint8List> downloadReceiptPdf(String transactionId);

  Future<QrScanResultModel> scanQrCode(String rawPayload);

  Future<void> sendReceipt({
    required String transactionId,
    required String channel,
  });

  Future<CashOperationResultModel> submitCashOperation({
    required CashOperationType type,
    String? customerPhone,
    String? customerToken,
    required int amount,
    required String idempotencyKey,
    required String agentPin,
  });
}

class AgentRepositoryImpl implements AgentRepository {
  AgentRepositoryImpl(this._remote);

  final AgentRemoteDataSource _remote;

  @override
  Future<AgentProfileModel> getProfile({Options? options}) =>
      _remote.getMe(options: options);

  @override
  Future<List<AgentAccountModel>> getAccounts() => _remote.getAccounts();

  @override
  Future<AgentAccountModel> getAccountDetail(String accountId) =>
      _remote.getAccountDetail(accountId);

  @override
  Future<List<CommissionItemModel>> getCommissions(CommissionPeriod period) {
    final (from, to) = period.range(DateTime.now());
    return _remote.getCommissions(
      from: Formatters.apiDate(from),
      to: Formatters.apiDate(to),
    );
  }

  @override
  Future<List<AgentTransactionModel>> getTransactions({
    int page = 0,
    int size = AppConfig.transactionsPageSize,
    CommissionPeriod? period,
  }) {
    String? from;
    String? to;
    if (period != null) {
      final (start, end) = period.range(DateTime.now());
      from = Formatters.apiDate(start);
      to = Formatters.apiDate(end);
    }
    return _remote.getTransactions(page: page, size: size, from: from, to: to);
  }

  @override
  Future<AgentTransactionModel> getTransactionDetail(String transactionId) =>
      _remote.getTransactionDetail(transactionId);

  @override
  Future<Uint8List> downloadReceiptPdf(String transactionId) =>
      _remote.downloadReceiptPdf(transactionId);

  @override
  Future<QrScanResultModel> scanQrCode(String rawPayload) =>
      _remote.scanQrCode(rawPayload);

  @override
  Future<void> sendReceipt({
    required String transactionId,
    required String channel,
  }) =>
      _remote.sendReceipt(transactionId: transactionId, channel: channel);

  @override
  Future<CashOperationResultModel> submitCashOperation({
    required CashOperationType type,
    String? customerPhone,
    String? customerToken,
    required int amount,
    required String idempotencyKey,
    required String agentPin,
  }) {
    return switch (type) {
      CashOperationType.cashIn => _remote.cashIn(
          customerPhone: customerPhone,
          customerQr: customerToken,
          amount: amount,
          idempotencyKey: idempotencyKey,
          agentPin: agentPin,
        ),
      CashOperationType.cashOut => _remote.cashOut(
          customerPhone: customerPhone,
          customerCode: customerToken,
          amount: amount,
          idempotencyKey: idempotencyKey,
          agentPin: agentPin,
        ),
    };
  }
}
