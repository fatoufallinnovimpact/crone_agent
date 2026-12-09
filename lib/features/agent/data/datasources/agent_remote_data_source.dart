import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/config/api_endpoints.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../models/agent_account_model.dart';
import '../models/agent_profile_model.dart';
import '../models/agent_transaction_model.dart';
import '../models/cash_operation_result_model.dart';
import '../models/commission_item_model.dart';
import '../models/notification_item_model.dart';
import '../models/qr_scan_result_model.dart';

/// Appels HTTP du module Agents.
class AgentRemoteDataSource {
  AgentRemoteDataSource(this._client);

  final ApiClient _client;

  /// GET /agents/me
  Future<AgentProfileModel> getMe({Options? options}) async {
    try {
      final res =
          await _client.dio.get(ApiEndpoints.agentsMe, options: options);
      final profile = AgentProfileModel.fromEnvelope(res.data);
      if (profile == null) {
        throw const ApiException.key('errors.invalid_response');
      }
      return profile;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// GET /accounts/me
  Future<List<AgentAccountModel>> getAccounts() async {
    try {
      final res = await _client.dio.get(ApiEndpoints.accountsMe);
      return AgentAccountModel.listFromEnvelope(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// GET /accounts/{accountId}
  Future<AgentAccountModel> getAccountDetail(String accountId) async {
    try {
      final res =
          await _client.dio.get(ApiEndpoints.accountDetail(accountId));
      final account = AgentAccountModel.fromEnvelope(res.data);
      if (account == null) {
        throw const ApiException.key('errors.invalid_response');
      }
      return account;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// GET /agents/me/commissions?from=YYYY-MM-DD&to=YYYY-MM-DD
  Future<List<CommissionItemModel>> getCommissions({
    required String from,
    required String to,
  }) async {
    try {
      final res = await _client.dio.get(
        ApiEndpoints.agentsMeCommissions,
        queryParameters: {'from': from, 'to': to},
      );
      return CommissionItemModel.listFromEnvelope(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /agents/cash-in (soit par `customerPhone`, soit par `customerQr`)
  Future<CashOperationResultModel> cashIn({
    String? customerPhone,
    String? customerQr,
    required int amount,
    required String idempotencyKey,
    required String agentPin,
  }) async {
    try {
      final res = await _client.dio.post(
        ApiEndpoints.agentsCashIn,
        data: {
          if (customerPhone != null && customerPhone.isNotEmpty)
            'customerPhone': customerPhone,
          if (customerQr != null && customerQr.isNotEmpty)
            'customerQr': customerQr,
          'amount': amount,
          'idempotencyKey': idempotencyKey,
          'agentPin': agentPin,
        },
      );
      final result = CashOperationResultModel.fromEnvelope(res.data);
      if (result == null) {
        throw const ApiException.key('errors.invalid_response');
      }
      return result;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /agents/cash-out (soit par `customerPhone`, soit par `customerCode`)
  Future<CashOperationResultModel> cashOut({
    String? customerPhone,
    String? customerCode,
    required int amount,
    required String idempotencyKey,
    required String agentPin,
  }) async {
    try {
      final res = await _client.dio.post(
        ApiEndpoints.agentsCashOut,
        data: {
          if (customerPhone != null && customerPhone.isNotEmpty)
            'customerPhone': customerPhone,
          if (customerCode != null && customerCode.isNotEmpty)
            'customerCode': customerCode,
          'amount': amount,
          'idempotencyKey': idempotencyKey,
          'agentPin': agentPin,
        },
      );
      final result = CashOperationResultModel.fromEnvelope(res.data);
      if (result == null) {
        throw const ApiException.key('errors.invalid_response');
      }
      return result;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// GET /transactions
  Future<List<AgentTransactionModel>> getTransactions({
    int page = 0,
    int size = AppConfig.transactionsPageSize,
    String? from,
    String? to,
  }) async {
    try {
      final res = await _client.dio.get(
        ApiEndpoints.transactions,
        queryParameters: {
          'page': page,
          'size': size,
          'sortBy': 'createdAt',
          'sortDirection': 'desc',
          if (from != null && from.isNotEmpty) 'from': from,
          if (to != null && to.isNotEmpty) 'to': to,
        },
      );
      return AgentTransactionModel.listFromEnvelope(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// GET /transactions/{transactionId}
  Future<AgentTransactionModel> getTransactionDetail(
    String transactionId,
  ) async {
    try {
      final res = await _client.dio.get(
        ApiEndpoints.transactionDetail(transactionId),
      );
      final tx = AgentTransactionModel.fromEnvelope(res.data);
      if (tx == null) throw const ApiException.key('errors.invalid_response');
      return tx;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// GET /transactions/{transactionId}/receipt (PDF)
  Future<Uint8List> downloadReceiptPdf(String transactionId) async {
    try {
      final res = await _client.dio.get<List<int>>(
        ApiEndpoints.transactionReceipt(transactionId),
        options: Options(
          responseType: ResponseType.bytes,
          headers: {AppConfig.headerAccept: AppConfig.mimePdf},
        ),
      );
      final bytes = res.data;
      if (bytes == null || bytes.isEmpty) {
        throw const ApiException.key('errors.invalid_response');
      }
      return Uint8List.fromList(bytes);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /qr/scan?payload=... (même logique que Crone Marchand :
  /// payload complet → token extrait → fallback local CRONE:v1).
  Future<QrScanResultModel> scanQrCode(String rawPayload) async {
    final raw = rawPayload.trim();
    if (raw.isEmpty) throw const ApiException.key('errors.qr_invalid');

    final extractedToken = QrScanResultModel.extractTokenFromPayload(raw);
    QrScanResultModel? firstResult;

    try {
      final res = await _client.dio.post(
        ApiEndpoints.qrScan,
        queryParameters: {'payload': raw},
        data: '',
      );
      firstResult = QrScanResultModel.fromEnvelope(res.data, fallbackRaw: raw);
      if (firstResult != null &&
          firstResult.displayName != null &&
          firstResult.displayName!.isNotEmpty) {
        return firstResult;
      }
    } catch (_) {}

    if (extractedToken.isNotEmpty && extractedToken != raw) {
      try {
        final res = await _client.dio.post(
          ApiEndpoints.qrScan,
          queryParameters: {'payload': extractedToken},
          data: '',
        );
        final tokenResult = QrScanResultModel.fromEnvelope(
          res.data,
          fallbackRaw: extractedToken,
        );
        if (tokenResult != null) return tokenResult;
      } catch (_) {}
    }

    if (firstResult != null) return firstResult;

    final local = QrScanResultModel.fromLocalPayload(raw);
    if (local != null) return local;

    throw const ApiException.key('errors.qr_invalid');
  }

  /// POST /transactions/{transactionId}/receipt/send
  Future<void> sendReceipt({
    required String transactionId,
    required String channel,
  }) async {
    try {
      await _client.dio.post(
        ApiEndpoints.transactionReceiptSend(transactionId),
        data: {'channel': channel},
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// GET /notifications (paginées)
  Future<List<NotificationItemModel>> getNotifications({
    int page = 0,
    int size = AppConfig.transactionsPageSize,
  }) async {
    try {
      final res = await _client.dio.get(
        ApiEndpoints.notifications,
        queryParameters: {
          'page': page,
          'size': size,
          'sortBy': 'createdAt',
          'sortDirection': 'desc',
        },
      );
      return NotificationItemModel.listFromEnvelope(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// PATCH /notifications/{notificationId}/read
  Future<void> markNotificationRead(String notificationId) async {
    try {
      await _client.dio.patch(ApiEndpoints.notificationMarkRead(notificationId));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
