import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/biometric/biometric_service.dart';
import '../../../auth/data/repositories/auth_repository.dart';

// ── Events ───────────────────────────────────────────────────────────────────
sealed class AgentProfileEvent extends Equatable {
  const AgentProfileEvent();
  @override
  List<Object?> get props => [];
}

class AgentProfileStarted extends AgentProfileEvent {
  const AgentProfileStarted();
}

class AgentBiometricToggled extends AgentProfileEvent {
  const AgentBiometricToggled({required this.enabled});
  final bool enabled;
  @override
  List<Object?> get props => [enabled];
}

class AgentLogoutRequested extends AgentProfileEvent {
  const AgentLogoutRequested();
}

// ── State ────────────────────────────────────────────────────────────────────
enum AgentProfileStatus { idle, loggedOut }

class AgentProfileState extends Equatable {
  const AgentProfileState({
    this.biometricAvailable = false,
    this.biometricEnabled = false,
    this.biometricType,
    this.status = AgentProfileStatus.idle,
  });

  final bool biometricAvailable;
  final bool biometricEnabled;
  final BiometricType? biometricType;
  final AgentProfileStatus status;

  AgentProfileState copyWith({
    bool? biometricAvailable,
    bool? biometricEnabled,
    BiometricType? biometricType,
    AgentProfileStatus? status,
  }) {
    return AgentProfileState(
      biometricAvailable: biometricAvailable ?? this.biometricAvailable,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      biometricType: biometricType ?? this.biometricType,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [
        biometricAvailable,
        biometricEnabled,
        biometricType,
        status,
      ];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────
class AgentProfileBloc extends Bloc<AgentProfileEvent, AgentProfileState> {
  AgentProfileBloc({
    required AuthRepository authRepository,
    required BiometricService biometricService,
  })  : _auth = authRepository,
        _biometric = biometricService,
        super(const AgentProfileState()) {
    on<AgentProfileStarted>(_onStarted);
    on<AgentBiometricToggled>(_onBiometricToggled);
    on<AgentLogoutRequested>(_onLogout);
  }

  final AuthRepository _auth;
  final BiometricService _biometric;

  Future<void> _onStarted(
    AgentProfileStarted event,
    Emitter<AgentProfileState> emit,
  ) async {
    final available = await _biometric.canCheckBiometrics();
    final enabled = await _biometric.isBiometricEnabled();
    final type = await _biometric.getPrimaryBiometricType();
    emit(state.copyWith(
      biometricAvailable: available,
      biometricEnabled: enabled,
      biometricType: type,
    ));
  }

  Future<void> _onBiometricToggled(
    AgentBiometricToggled event,
    Emitter<AgentProfileState> emit,
  ) async {
    await _biometric.setBiometricEnabled(event.enabled);
    emit(state.copyWith(biometricEnabled: event.enabled));
  }

  Future<void> _onLogout(
    AgentLogoutRequested event,
    Emitter<AgentProfileState> emit,
  ) async {
    await _auth.logout();
    emit(state.copyWith(status: AgentProfileStatus.loggedOut));
  }
}
