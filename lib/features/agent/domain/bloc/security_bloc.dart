import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/data/models/user_session_model.dart';
import '../../../auth/data/repositories/auth_repository.dart';

// ── Events ───────────────────────────────────────────────────────────────────
sealed class SecurityEvent extends Equatable {
  const SecurityEvent();
  @override
  List<Object?> get props => [];
}

class SecurityPinChangeRequested extends SecurityEvent {
  const SecurityPinChangeRequested({
    required this.oldPin,
    required this.newPin,
  });
  final String oldPin;
  final String newPin;
  @override
  List<Object?> get props => [oldPin, newPin];
}

class SecurityPinDisableRequested extends SecurityEvent {
  const SecurityPinDisableRequested(this.pin);
  final String pin;
  @override
  List<Object?> get props => [pin];
}

class SecurityPhoneInitiateRequested extends SecurityEvent {
  const SecurityPhoneInitiateRequested({
    required this.pin,
    required this.newLocalPhone,
  });
  final String pin;
  final String newLocalPhone;
  @override
  List<Object?> get props => [pin, newLocalPhone];
}

class SecurityPhoneConfirmRequested extends SecurityEvent {
  const SecurityPhoneConfirmRequested({
    required this.newLocalPhone,
    required this.oldPhoneOtp,
    required this.newPhoneOtp,
  });
  final String newLocalPhone;
  final String oldPhoneOtp;
  final String newPhoneOtp;
  @override
  List<Object?> get props => [newLocalPhone, oldPhoneOtp, newPhoneOtp];
}

class SecuritySessionsLoaded extends SecurityEvent {
  const SecuritySessionsLoaded();
}

class SecuritySessionRevokeRequested extends SecurityEvent {
  const SecuritySessionRevokeRequested(this.sessionId);
  final String sessionId;
  @override
  List<Object?> get props => [sessionId];
}

// ── State ────────────────────────────────────────────────────────────────────
enum SecurityStatus {
  idle,
  busy,
  pinChanged,
  pinDisabled,
  phoneOtpSent,
  phoneChanged,
  sessionRevoked,
  failure,
}

class SecurityState extends Equatable {
  const SecurityState({
    this.status = SecurityStatus.idle,
    this.sessions = const [],
    this.isLoadingSessions = false,
    this.error,
  });

  final SecurityStatus status;
  final List<UserSessionModel> sessions;
  final bool isLoadingSessions;
  final ApiException? error;

  bool get isBusy => status == SecurityStatus.busy;

  SecurityState copyWith({
    SecurityStatus? status,
    List<UserSessionModel>? sessions,
    bool? isLoadingSessions,
    ApiException? error,
  }) {
    return SecurityState(
      status: status ?? SecurityStatus.idle,
      sessions: sessions ?? this.sessions,
      isLoadingSessions: isLoadingSessions ?? this.isLoadingSessions,
      error: error,
    );
  }

  @override
  List<Object?> get props => [status, sessions, isLoadingSessions, error];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────
class SecurityBloc extends Bloc<SecurityEvent, SecurityState> {
  SecurityBloc({required AuthRepository authRepository})
      : _auth = authRepository,
        super(const SecurityState()) {
    on<SecurityPinChangeRequested>(_onChangePin);
    on<SecurityPinDisableRequested>(_onDisablePin);
    on<SecurityPhoneInitiateRequested>(_onInitiatePhone);
    on<SecurityPhoneConfirmRequested>(_onConfirmPhone);
    on<SecuritySessionsLoaded>(_onLoadSessions);
    on<SecuritySessionRevokeRequested>(_onRevokeSession);
  }

  final AuthRepository _auth;

  Future<void> _onChangePin(
    SecurityPinChangeRequested event,
    Emitter<SecurityState> emit,
  ) async {
    emit(state.copyWith(status: SecurityStatus.busy));
    try {
      await _auth.changePin(oldPin: event.oldPin, newPin: event.newPin);
      emit(state.copyWith(status: SecurityStatus.pinChanged));
      emit(state.copyWith());
    } on ApiException catch (e) {
      emit(state.copyWith(status: SecurityStatus.failure, error: e));
      emit(state.copyWith());
    } catch (_) {
      emit(state.copyWith(
        status: SecurityStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
      emit(state.copyWith());
    }
  }

  Future<void> _onDisablePin(
    SecurityPinDisableRequested event,
    Emitter<SecurityState> emit,
  ) async {
    emit(state.copyWith(status: SecurityStatus.busy));
    try {
      await _auth.disablePin(pin: event.pin);
      emit(state.copyWith(status: SecurityStatus.pinDisabled));
      emit(state.copyWith());
    } on ApiException catch (e) {
      emit(state.copyWith(status: SecurityStatus.failure, error: e));
      emit(state.copyWith());
    } catch (_) {
      emit(state.copyWith(
        status: SecurityStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
      emit(state.copyWith());
    }
  }

  Future<void> _onInitiatePhone(
    SecurityPhoneInitiateRequested event,
    Emitter<SecurityState> emit,
  ) async {
    emit(state.copyWith(status: SecurityStatus.busy));
    try {
      await _auth.initiatePhoneChange(
        pin: event.pin,
        newPhone: Formatters.fullPhone(event.newLocalPhone),
      );
      emit(state.copyWith(status: SecurityStatus.phoneOtpSent));
      emit(state.copyWith());
    } on ApiException catch (e) {
      emit(state.copyWith(status: SecurityStatus.failure, error: e));
      emit(state.copyWith());
    } catch (_) {
      emit(state.copyWith(
        status: SecurityStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
      emit(state.copyWith());
    }
  }

  Future<void> _onConfirmPhone(
    SecurityPhoneConfirmRequested event,
    Emitter<SecurityState> emit,
  ) async {
    emit(state.copyWith(status: SecurityStatus.busy));
    try {
      await _auth.confirmPhoneChange(
        newPhone: Formatters.fullPhone(event.newLocalPhone),
        oldPhoneOtp: event.oldPhoneOtp,
        newPhoneOtp: event.newPhoneOtp,
      );
      emit(state.copyWith(status: SecurityStatus.phoneChanged));
      emit(state.copyWith());
    } on ApiException catch (e) {
      emit(state.copyWith(status: SecurityStatus.failure, error: e));
      emit(state.copyWith());
    } catch (_) {
      emit(state.copyWith(
        status: SecurityStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
      emit(state.copyWith());
    }
  }

  Future<void> _onLoadSessions(
    SecuritySessionsLoaded event,
    Emitter<SecurityState> emit,
  ) async {
    emit(state.copyWith(isLoadingSessions: true));
    try {
      final list = await _auth.getSessions();
      emit(state.copyWith(sessions: list, isLoadingSessions: false));
    } on ApiException catch (e) {
      emit(state.copyWith(
        isLoadingSessions: false,
        status: SecurityStatus.failure,
        error: e,
      ));
      emit(state.copyWith());
    } catch (_) {
      emit(state.copyWith(isLoadingSessions: false));
    }
  }

  Future<void> _onRevokeSession(
    SecuritySessionRevokeRequested event,
    Emitter<SecurityState> emit,
  ) async {
    emit(state.copyWith(status: SecurityStatus.busy));
    try {
      await _auth.revokeSession(event.sessionId);
      final remaining =
          state.sessions.where((s) => s.id != event.sessionId).toList();
      emit(state.copyWith(
        sessions: remaining,
        status: SecurityStatus.sessionRevoked,
      ));
      emit(state.copyWith());
    } on ApiException catch (e) {
      emit(state.copyWith(status: SecurityStatus.failure, error: e));
      emit(state.copyWith());
    } catch (_) {
      emit(state.copyWith(
        status: SecurityStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
      emit(state.copyWith());
    }
  }
}
