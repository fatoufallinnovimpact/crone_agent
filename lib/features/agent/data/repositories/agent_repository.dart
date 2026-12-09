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
import '../models/notification_item_model.dart';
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

  Future<List<NotificationItemModel>> getNotifications({
    int page = 0,
    int size = AppConfig.transactionsPageSize,
  });

  Future<void> markNotificationRead(String notificationId);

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
  }) async {
    if (period == null) {
      return _remote.getTransactions(page: page, size: size);
    }

    final (start, end) = period.range(DateTime.now());
    // 1. Format ISO-8601 UTC (Instant / OffsetDateTime Spring Boot)
    try {
      return await _remote.getTransactions(
        page: page,
        size: size,
        from: start.toUtc().toIso8601String(),
        to: end.toUtc().toIso8601String(),
      );
    } catch (_) {}

    // 2. Format date simple yyyy-MM-dd
    try {
      return await _remote.getTransactions(
        page: page,
        size: size,
        from: Formatters.apiDate(start),
        to: Formatters.apiDate(end),
      );
    } catch (_) {}

    // 3. Fallback garanti : récupération + filtrage local strict sur [start, end]
    final all = await _remote.getTransactions(page: page, size: size);
    return all.where((tx) {
      final dt = tx.effectiveDate?.toLocal();
      if (dt == null) return false;
      return !dt.isBefore(start) && !dt.isAfter(end);
    }).toList();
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
  Future<List<NotificationItemModel>> getNotifications({
    int page = 0,
    int size = AppConfig.transactionsPageSize,
  }) =>
      _remote.getNotifications(page: page, size: size);

  @override
  Future<void> markNotificationRead(String notificationId) =>
      _remote.markNotificationRead(notificationId);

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
