import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/models/agent_transaction_model.dart';
import '../../data/models/commission_item_model.dart';
import '../../data/models/commission_period.dart';
import '../../data/repositories/agent_repository.dart';

enum CommissionsSection { transactions, commissions }

// ── Events ───────────────────────────────────────────────────────────────────
sealed class CommissionsEvent extends Equatable {
  const CommissionsEvent();
  @override
  List<Object?> get props => [];
}

class CommissionsPeriodSelected extends CommissionsEvent {
  const CommissionsPeriodSelected(this.period);
  final CommissionPeriod period;
  @override
  List<Object?> get props => [period];
}

class CommissionsSectionSelected extends CommissionsEvent {
  const CommissionsSectionSelected(this.section);
  final CommissionsSection section;
  @override
  List<Object?> get props => [section];
}

class CommissionsRefreshRequested extends CommissionsEvent {
  const CommissionsRefreshRequested({this.silent = false});
  final bool silent;
  @override
  List<Object?> get props => [silent];
}

// ── State ────────────────────────────────────────────────────────────────────
enum CommissionsStatus { idle, loading, loaded, failure }

class CommissionsState extends Equatable {
  const CommissionsState({
    this.period = CommissionPeriod.today,
    this.section = CommissionsSection.transactions,
    this.status = CommissionsStatus.idle,
    this.items = const [],
    this.transactions = const [],
    this.error,
  });

  final CommissionPeriod period;
  final CommissionsSection section;
  final CommissionsStatus status;
  final List<CommissionItemModel> items;
  final List<AgentTransactionModel> transactions;
  final ApiException? error;

  bool get isLoading => status == CommissionsStatus.loading;
  int get operationsCount =>
      transactions.isNotEmpty ? transactions.length : items.length;
  num get totalCommission =>
      items.fold<num>(0, (sum, item) => sum + item.commissionAmount);
  num get totalVolume => items.isNotEmpty
      ? items.fold<num>(0, (sum, item) => sum + item.baseAmount)
      : transactions.fold<num>(0, (sum, tx) => sum + tx.amount);

  CommissionsState copyWith({
    CommissionPeriod? period,
    CommissionsSection? section,
    CommissionsStatus? status,
    List<CommissionItemModel>? items,
    List<AgentTransactionModel>? transactions,
    ApiException? error,
  }) {
    return CommissionsState(
      period: period ?? this.period,
      section: section ?? this.section,
      status: status ?? this.status,
      items: items ?? this.items,
      transactions: transactions ?? this.transactions,
      error: error,
    );
  }

  @override
  List<Object?> get props =>
      [period, section, status, items, transactions, error];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────
/// Connecté à `GET /agents/me/commissions` et `GET /transactions`.
class CommissionsBloc extends Bloc<CommissionsEvent, CommissionsState> {
  CommissionsBloc({required AgentRepository agentRepository})
      : _repo = agentRepository,
        super(const CommissionsState()) {
    on<CommissionsPeriodSelected>(_onPeriodSelected);
    on<CommissionsSectionSelected>(_onSectionSelected);
    on<CommissionsRefreshRequested>(_onRefresh);
  }

  final AgentRepository _repo;

  Future<void> _onPeriodSelected(
    CommissionsPeriodSelected event,
    Emitter<CommissionsState> emit,
  ) async {
    emit(state.copyWith(period: event.period));
    await _load(event.period, emit, silent: false);
  }

  void _onSectionSelected(
    CommissionsSectionSelected event,
    Emitter<CommissionsState> emit,
  ) {
    emit(state.copyWith(section: event.section));
  }

  Future<void> _onRefresh(
    CommissionsRefreshRequested event,
    Emitter<CommissionsState> emit,
  ) async {
    await _load(state.period, emit, silent: event.silent);
  }

  Future<void> _load(
    CommissionPeriod period,
    Emitter<CommissionsState> emit, {
    required bool silent,
  }) async {
    if (!silent) {
      emit(state.copyWith(status: CommissionsStatus.loading));
    }
    try {
      final results = await Future.wait([
        _repo.getCommissions(period),
        _repo
            .getTransactions(period: period)
            .then<List<AgentTransactionModel>>((v) => v)
            .catchError((_) => <AgentTransactionModel>[]),
      ]);
      // Ignorer la réponse si l'utilisateur a déjà changé de période entre-temps.
      if (state.period != period) return;
      emit(state.copyWith(
        status: CommissionsStatus.loaded,
        items: results[0] as List<CommissionItemModel>,
        transactions: results[1] as List<AgentTransactionModel>,
      ));
    } on ApiException catch (e) {
      if (!silent) {
        emit(state.copyWith(status: CommissionsStatus.failure, error: e));
      }
    } catch (_) {
      if (!silent) {
        emit(state.copyWith(
          status: CommissionsStatus.failure,
          error: const ApiException.key('errors.unknown'),
        ));
      }
    }
  }
}
