import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../auth/data/models/user_profile_model.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../data/models/agent_account_model.dart';
import '../../data/models/agent_profile_model.dart';
import '../../data/models/agent_transaction_model.dart';
import '../../data/repositories/agent_repository.dart';

// ── Events ───────────────────────────────────────────────────────────────────
sealed class AgentHomeEvent extends Equatable {
  const AgentHomeEvent();
  @override
  List<Object?> get props => [];
}

class AgentHomeLoaded extends AgentHomeEvent {
  const AgentHomeLoaded({this.silent = false});
  final bool silent;
  @override
  List<Object?> get props => [silent];
}

class AgentAccountDetailRequested extends AgentHomeEvent {
  const AgentAccountDetailRequested(this.accountId);
  final String accountId;
  @override
  List<Object?> get props => [accountId];
}

class AgentBalanceVisibilityToggled extends AgentHomeEvent {
  const AgentBalanceVisibilityToggled();
}

class AgentHomeUserUpdated extends AgentHomeEvent {
  const AgentHomeUserUpdated(this.user);
  final UserProfileModel user;
  @override
  List<Object?> get props => [user];
}

// ── State ────────────────────────────────────────────────────────────────────
enum AgentHomeStatus { initial, loading, loaded, failure }

class AgentHomeState extends Equatable {
  const AgentHomeState({
    this.status = AgentHomeStatus.initial,
    this.user,
    this.agentProfile,
    this.primaryAccount,
    this.recentTransactions = const [],
    this.savedPhone,
    this.balanceVisible = true,
    this.error,
  });

  final AgentHomeStatus status;

  /// Profil utilisateur issu de `GET /auth/users/me` (nom, prénom, KYC, etc.).
  final UserProfileModel? user;

  /// Profil métier agent issu de `GET /agents/me` (code agent, taux, etc.).
  final AgentProfileModel? agentProfile;

  /// Compte principal issu de `GET /accounts/me` / `GET /accounts/{accountId}`.
  final AgentAccountModel? primaryAccount;

  /// Dernières transactions issues de `GET /transactions`.
  final List<AgentTransactionModel> recentTransactions;

  /// Téléphone complet mémorisé lors de la connexion (non masqué).
  final String? savedPhone;

  final bool balanceVisible;
  final ApiException? error;

  num? get availableBalance => primaryAccount?.availableBalance;

  String get displayName {
    if (user != null && user!.fullName.isNotEmpty) return user!.fullName;
    if (agentProfile != null && agentProfile!.commercialName.isNotEmpty) {
      return agentProfile!.commercialName;
    }
    return '';
  }

  String get displayPhone {
    if (savedPhone != null && savedPhone!.isNotEmpty) return savedPhone!;
    return user?.phone ?? '';
  }

  bool get isVerified => user?.isVerified ?? false;

  AgentHomeState copyWith({
    AgentHomeStatus? status,
    UserProfileModel? user,
    AgentProfileModel? agentProfile,
    AgentAccountModel? primaryAccount,
    List<AgentTransactionModel>? recentTransactions,
    String? savedPhone,
    bool? balanceVisible,
    ApiException? error,
  }) {
    return AgentHomeState(
      status: status ?? this.status,
      user: user ?? this.user,
      agentProfile: agentProfile ?? this.agentProfile,
      primaryAccount: primaryAccount ?? this.primaryAccount,
      recentTransactions: recentTransactions ?? this.recentTransactions,
      savedPhone: savedPhone ?? this.savedPhone,
      balanceVisible: balanceVisible ?? this.balanceVisible,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
        status,
        user,
        agentProfile,
        primaryAccount,
        recentTransactions,
        savedPhone,
        balanceVisible,
        error,
      ];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────
class AgentHomeBloc extends Bloc<AgentHomeEvent, AgentHomeState> {
  AgentHomeBloc({
    required AuthRepository authRepository,
    required AgentRepository agentRepository,
    AgentHomeState? initialState,
  })  : _auth = authRepository,
        _agent = agentRepository,
        super(initialState ?? const AgentHomeState()) {
    on<AgentHomeLoaded>(_onLoaded);
    on<AgentAccountDetailRequested>(_onAccountDetail);
    on<AgentBalanceVisibilityToggled>(_onToggleBalance);
    on<AgentHomeUserUpdated>(
      (event, emit) => emit(state.copyWith(user: event.user)),
    );
  }

  final AuthRepository _auth;
  final AgentRepository _agent;

  /// Précharge toutes les données de l'accueil pendant la connexion
  /// afin que l'écran Accueil s'affiche instantanément déjà rempli.
  static Future<AgentHomeState> preload({
    required AuthRepository authRepository,
    required AgentRepository agentRepository,
    UserProfileModel? preloadedUser,
  }) async {
    try {
      final results = await Future.wait([
        authRepository.getSavedPhone(),
        preloadedUser != null
            ? Future.value(preloadedUser)
            : authRepository.getCurrentUser(),
        agentRepository
            .getProfile()
            .then<AgentProfileModel?>((v) => v)
            .catchError((_) => null),
        agentRepository
            .getAccounts()
            .then<List<AgentAccountModel>>((v) => v)
            .catchError((_) => <AgentAccountModel>[]),
        agentRepository
            .getTransactions(page: 0, size: AppConfig.recentTransactionsLimit)
            .then<List<AgentTransactionModel>>((v) => v)
            .catchError((_) => <AgentTransactionModel>[]),
      ]);

      final accounts = results[3] as List<AgentAccountModel>;
      final primary = accounts.isEmpty
          ? null
          : accounts.firstWhere(
              (a) => a.isPrimary,
              orElse: () => accounts.first,
            );

      return AgentHomeState(
        status: AgentHomeStatus.loaded,
        savedPhone: results[0] as String?,
        user: results[1] as UserProfileModel,
        agentProfile: results[2] as AgentProfileModel?,
        primaryAccount: primary,
        recentTransactions: results[4] as List<AgentTransactionModel>,
      );
    } catch (_) {
      return AgentHomeState(user: preloadedUser);
    }
  }

  Future<void> _onLoaded(
    AgentHomeLoaded event,
    Emitter<AgentHomeState> emit,
  ) async {
    if (!event.silent) {
      emit(state.copyWith(status: AgentHomeStatus.loading));
    }
    try {
      final loaded = await preload(
        authRepository: _auth,
        agentRepository: _agent,
      );
      emit(state.copyWith(
        status: AgentHomeStatus.loaded,
        savedPhone: loaded.savedPhone,
        user: loaded.user,
        agentProfile: loaded.agentProfile,
        primaryAccount: loaded.primaryAccount,
        recentTransactions: loaded.recentTransactions,
      ));
    } on ApiException catch (e) {
      emit(state.copyWith(status: AgentHomeStatus.failure, error: e));
    } catch (_) {
      emit(state.copyWith(
        status: AgentHomeStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
    }
  }

  Future<void> _onAccountDetail(
    AgentAccountDetailRequested event,
    Emitter<AgentHomeState> emit,
  ) async {
    try {
      final detail = await _agent.getAccountDetail(event.accountId);
      emit(state.copyWith(primaryAccount: detail));
    } catch (_) {
      // On garde le compte déjà chargé en cas d'erreur ponctuelle.
    }
  }

  void _onToggleBalance(
    AgentBalanceVisibilityToggled event,
    Emitter<AgentHomeState> emit,
  ) {
    emit(state.copyWith(balanceVisible: !state.balanceVisible));
  }
}
