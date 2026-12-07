import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/models/agent_transaction_model.dart';
import '../../data/repositories/agent_repository.dart';

// ── Events ───────────────────────────────────────────────────────────────────
sealed class TransactionDetailEvent extends Equatable {
  const TransactionDetailEvent();
  @override
  List<Object?> get props => [];
}

class TransactionDetailRequested extends TransactionDetailEvent {
  const TransactionDetailRequested(this.transactionId);
  final String transactionId;
  @override
  List<Object?> get props => [transactionId];
}

class TransactionReceiptDownloadRequested extends TransactionDetailEvent {
  const TransactionReceiptDownloadRequested();
}

class TransactionReceiptSendRequested extends TransactionDetailEvent {
  const TransactionReceiptSendRequested(this.channel);
  final String channel;
  @override
  List<Object?> get props => [channel];
}

// ── State ────────────────────────────────────────────────────────────────────
enum TransactionDetailActionStatus {
  idle,
  loadingDetail,
  downloadingPdf,
  pdfReady,
  sendingReceipt,
  receiptSent,
  failure,
}

class TransactionDetailState extends Equatable {
  const TransactionDetailState({
    required this.transaction,
    this.actionStatus = TransactionDetailActionStatus.idle,
    this.pdfFilePath,
    this.sentChannel,
    this.error,
  });

  final AgentTransactionModel transaction;
  final TransactionDetailActionStatus actionStatus;
  final String? pdfFilePath;
  final String? sentChannel;
  final ApiException? error;

  bool get isDownloading =>
      actionStatus == TransactionDetailActionStatus.downloadingPdf;
  bool get isSending =>
      actionStatus == TransactionDetailActionStatus.sendingReceipt;

  TransactionDetailState copyWith({
    AgentTransactionModel? transaction,
    TransactionDetailActionStatus? actionStatus,
    String? pdfFilePath,
    String? sentChannel,
    ApiException? error,
  }) {
    return TransactionDetailState(
      transaction: transaction ?? this.transaction,
      actionStatus: actionStatus ?? TransactionDetailActionStatus.idle,
      pdfFilePath: pdfFilePath,
      sentChannel: sentChannel,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
        transaction,
        actionStatus,
        pdfFilePath,
        sentChannel,
        error,
      ];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────
/// Connecté à :
/// - `GET /transactions/{transactionId}`
/// - `GET /transactions/{transactionId}/receipt`
/// - `POST /transactions/{transactionId}/receipt/send`
class TransactionDetailBloc
    extends Bloc<TransactionDetailEvent, TransactionDetailState> {
  TransactionDetailBloc({
    required AgentTransactionModel initialTransaction,
    required AgentRepository agentRepository,
  })  : _repo = agentRepository,
        super(TransactionDetailState(transaction: initialTransaction)) {
    on<TransactionDetailRequested>(_onLoadDetail);
    on<TransactionReceiptDownloadRequested>(_onDownloadPdf);
    on<TransactionReceiptSendRequested>(_onSendReceipt);
  }

  final AgentRepository _repo;

  Future<void> _onLoadDetail(
    TransactionDetailRequested event,
    Emitter<TransactionDetailState> emit,
  ) async {
    emit(state.copyWith(
      actionStatus: TransactionDetailActionStatus.loadingDetail,
    ));
    try {
      final detail = await _repo.getTransactionDetail(event.transactionId);
      emit(state.copyWith(transaction: detail));
    } on ApiException catch (e) {
      emit(state.copyWith(
        actionStatus: TransactionDetailActionStatus.failure,
        error: e,
      ));
    } catch (_) {
      emit(state.copyWith(
        actionStatus: TransactionDetailActionStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
    }
  }

  Future<Directory> _resolveDownloadsDir() async {
    if (Platform.isAndroid) {
      final publicDownloads = Directory('/storage/emulated/0/Download');
      if (await publicDownloads.exists()) {
        try {
          final probe = File('${publicDownloads.path}/.crone_probe');
          await probe.writeAsBytes(const [], flush: true);
          await probe.delete();
          return publicDownloads;
        } catch (_) {}
      }
      final extDownloads = await getDownloadsDirectory();
      if (extDownloads != null) return extDownloads;
      final ext = await getExternalStorageDirectory();
      if (ext != null) return ext;
    }
    return getApplicationDocumentsDirectory();
  }

  Future<void> _onDownloadPdf(
    TransactionReceiptDownloadRequested event,
    Emitter<TransactionDetailState> emit,
  ) async {
    if (state.isDownloading) return;
    emit(state.copyWith(
      actionStatus: TransactionDetailActionStatus.downloadingPdf,
    ));
    try {
      final bytes = await _repo.downloadReceiptPdf(state.transaction.id);
      final dir = await _resolveDownloadsDir();
      final ref = state.transaction.functionalReference.isNotEmpty
          ? state.transaction.functionalReference
          : state.transaction.id;
      final file = File('${dir.path}/crone_recu_$ref.pdf');
      await file.writeAsBytes(bytes, flush: true);
      emit(state.copyWith(
        actionStatus: TransactionDetailActionStatus.pdfReady,
        pdfFilePath: file.path,
      ));
      emit(state.copyWith());
    } on ApiException catch (e) {
      emit(state.copyWith(
        actionStatus: TransactionDetailActionStatus.failure,
        error: e,
      ));
      emit(state.copyWith());
    } catch (_) {
      emit(state.copyWith(
        actionStatus: TransactionDetailActionStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
      emit(state.copyWith());
    }
  }

  Future<void> _onSendReceipt(
    TransactionReceiptSendRequested event,
    Emitter<TransactionDetailState> emit,
  ) async {
    if (state.isSending) return;
    emit(state.copyWith(
      actionStatus: TransactionDetailActionStatus.sendingReceipt,
    ));
    try {
      await _repo.sendReceipt(
        transactionId: state.transaction.id,
        channel: event.channel,
      );
      emit(state.copyWith(
        actionStatus: TransactionDetailActionStatus.receiptSent,
        sentChannel: event.channel,
      ));
      emit(state.copyWith());
    } on ApiException catch (e) {
      emit(state.copyWith(
        actionStatus: TransactionDetailActionStatus.failure,
        error: e,
      ));
      emit(state.copyWith());
    } catch (_) {
      emit(state.copyWith(
        actionStatus: TransactionDetailActionStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
      emit(state.copyWith());
    }
  }
}
