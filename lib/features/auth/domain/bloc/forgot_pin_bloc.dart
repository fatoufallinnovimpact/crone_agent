import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/repositories/auth_repository.dart';

// ── Events ───────────────────────────────────────────────────────────────────
sealed class ForgotPinEvent extends Equatable {
  const ForgotPinEvent();
  @override
  List<Object?> get props => [];
}

class ForgotPinOtpRequested extends ForgotPinEvent {
  const ForgotPinOtpRequested({this.isWhatsApp = false});
  final bool isWhatsApp;
  @override
  List<Object?> get props => [isWhatsApp];
}

class ForgotPinOtpSubmitted extends ForgotPinEvent {
  const ForgotPinOtpSubmitted(this.code);
  final String code;
  @override
  List<Object?> get props => [code];
}

class ForgotPinDigitPressed extends ForgotPinEvent {
  const ForgotPinDigitPressed(this.digit);
  final String digit;
  @override
  List<Object?> get props => [digit];
}

class ForgotPinDeletePressed extends ForgotPinEvent {
  const ForgotPinDeletePressed();
}

class ForgotPinDobSelected extends ForgotPinEvent {
  const ForgotPinDobSelected(this.dobIso);
  final String dobIso;
  @override
  List<Object?> get props => [dobIso];
}

class ForgotPinResetSubmitted extends ForgotPinEvent {
  const ForgotPinResetSubmitted();
}

class ForgotPinStepBackPressed extends ForgotPinEvent {
  const ForgotPinStepBackPressed();
}

// ── State ────────────────────────────────────────────────────────────────────
enum ForgotPinStep { otp, newPin, confirmPin, dateOfBirth, success }

enum ForgotPinStatus { idle, loading, otpSent, pinMismatch, success, failure }

class ForgotPinState extends Equatable {
  const ForgotPinState({
    required this.fullPhone,
    this.step = ForgotPinStep.otp,
    this.isWhatsApp = false,
    this.setupToken = '',
    this.newPin = '',
    this.confirmPin = '',
    this.dobIso = '',
    this.status = ForgotPinStatus.idle,
    this.error,
  });

  final String fullPhone;
  final ForgotPinStep step;
  final bool isWhatsApp;
  final String setupToken;
  final String newPin;
  final String confirmPin;
  final String dobIso;
  final ForgotPinStatus status;
  final ApiException? error;

  bool get isLoading => status == ForgotPinStatus.loading;

  ForgotPinState copyWith({
    ForgotPinStep? step,
    bool? isWhatsApp,
    String? setupToken,
    String? newPin,
    String? confirmPin,
    String? dobIso,
    ForgotPinStatus? status,
    ApiException? error,
  }) {
    return ForgotPinState(
      fullPhone: fullPhone,
      step: step ?? this.step,
      isWhatsApp: isWhatsApp ?? this.isWhatsApp,
      setupToken: setupToken ?? this.setupToken,
      newPin: newPin ?? this.newPin,
      confirmPin: confirmPin ?? this.confirmPin,
      dobIso: dobIso ?? this.dobIso,
      status: status ?? ForgotPinStatus.idle,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
        fullPhone,
        step,
        isWhatsApp,
        setupToken,
        newPin,
        confirmPin,
        dobIso,
        status,
        error,
      ];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────
/// Flux réinitialisation PIN (identique à Crone Marchand) :
/// `POST /auth/otp/request` → `POST /auth/otp/verify` → `POST /auth/pin`.
class ForgotPinBloc extends Bloc<ForgotPinEvent, ForgotPinState> {
  ForgotPinBloc({
    required String localOrFullPhone,
    required AuthRepository authRepository,
  })  : _auth = authRepository,
        super(ForgotPinState(fullPhone: Formatters.fullPhone(localOrFullPhone))) {
    on<ForgotPinOtpRequested>(_onRequestOtp);
    on<ForgotPinOtpSubmitted>(_onVerifyOtp);
    on<ForgotPinDigitPressed>(_onPinDigit);
    on<ForgotPinDeletePressed>(_onPinDelete);
    on<ForgotPinDobSelected>(_onDobSelected);
    on<ForgotPinResetSubmitted>(_onResetSubmit);
    on<ForgotPinStepBackPressed>(_onStepBack);
  }

  final AuthRepository _auth;

  static const String _channelSms = 'SMS';
  static const String _channelWhatsApp = 'WHATSAPP';

  Future<void> _onRequestOtp(
    ForgotPinOtpRequested event,
    Emitter<ForgotPinState> emit,
  ) async {
    emit(state.copyWith(
      isWhatsApp: event.isWhatsApp,
      status: ForgotPinStatus.loading,
    ));
    try {
      await _auth.requestPinResetOtp(
        phone: state.fullPhone,
        channel: event.isWhatsApp ? _channelWhatsApp : _channelSms,
      );
      emit(state.copyWith(status: ForgotPinStatus.otpSent));
      emit(state.copyWith());
    } on ApiException catch (e) {
      emit(state.copyWith(status: ForgotPinStatus.failure, error: e));
      emit(state.copyWith());
    } catch (_) {
      emit(state.copyWith(
        status: ForgotPinStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
      emit(state.copyWith());
    }
  }

  Future<void> _onVerifyOtp(
    ForgotPinOtpSubmitted event,
    Emitter<ForgotPinState> emit,
  ) async {
    emit(state.copyWith(status: ForgotPinStatus.loading));
    try {
      final token = await _auth.verifyPinResetOtp(
        phone: state.fullPhone,
        code: event.code.trim(),
      );
      emit(state.copyWith(
        setupToken: token,
        step: ForgotPinStep.newPin,
        newPin: '',
        confirmPin: '',
      ));
    } on ApiException catch (e) {
      emit(state.copyWith(status: ForgotPinStatus.failure, error: e));
      emit(state.copyWith());
    } catch (_) {
      emit(state.copyWith(
        status: ForgotPinStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
      emit(state.copyWith());
    }
  }

  void _onPinDigit(
    ForgotPinDigitPressed event,
    Emitter<ForgotPinState> emit,
  ) {
    if (state.isLoading) return;
    if (state.step == ForgotPinStep.newPin) {
      if (state.newPin.length >= AppConfig.pinLength) return;
      final pin = state.newPin + event.digit;
      if (pin.length == AppConfig.pinLength) {
        emit(state.copyWith(
          newPin: pin,
          confirmPin: '',
          step: ForgotPinStep.confirmPin,
        ));
      } else {
        emit(state.copyWith(newPin: pin));
      }
    } else if (state.step == ForgotPinStep.confirmPin) {
      if (state.confirmPin.length >= AppConfig.pinLength) return;
      final confirm = state.confirmPin + event.digit;
      if (confirm.length == AppConfig.pinLength) {
        if (confirm != state.newPin) {
          emit(state.copyWith(
            confirmPin: '',
            status: ForgotPinStatus.pinMismatch,
          ));
          emit(state.copyWith(confirmPin: ''));
        } else {
          emit(state.copyWith(
            confirmPin: confirm,
            step: ForgotPinStep.dateOfBirth,
          ));
        }
      } else {
        emit(state.copyWith(confirmPin: confirm));
      }
    }
  }

  void _onPinDelete(
    ForgotPinDeletePressed event,
    Emitter<ForgotPinState> emit,
  ) {
    if (state.isLoading) return;
    if (state.step == ForgotPinStep.newPin && state.newPin.isNotEmpty) {
      emit(state.copyWith(
        newPin: state.newPin.substring(0, state.newPin.length - 1),
      ));
    } else if (state.step == ForgotPinStep.confirmPin) {
      if (state.confirmPin.isNotEmpty) {
        emit(state.copyWith(
          confirmPin:
              state.confirmPin.substring(0, state.confirmPin.length - 1),
        ));
      } else {
        emit(state.copyWith(step: ForgotPinStep.newPin, newPin: ''));
      }
    }
  }

  void _onDobSelected(
    ForgotPinDobSelected event,
    Emitter<ForgotPinState> emit,
  ) {
    emit(state.copyWith(dobIso: event.dobIso));
  }

  void _onStepBack(
    ForgotPinStepBackPressed event,
    Emitter<ForgotPinState> emit,
  ) {
    if (state.step == ForgotPinStep.dateOfBirth) {
      emit(state.copyWith(step: ForgotPinStep.confirmPin, confirmPin: ''));
    } else if (state.step == ForgotPinStep.confirmPin) {
      emit(state.copyWith(
        step: ForgotPinStep.newPin,
        newPin: '',
        confirmPin: '',
      ));
    } else if (state.step == ForgotPinStep.newPin) {
      emit(state.copyWith(step: ForgotPinStep.otp, newPin: '', confirmPin: ''));
    }
  }

  Future<void> _onResetSubmit(
    ForgotPinResetSubmitted event,
    Emitter<ForgotPinState> emit,
  ) async {
    emit(state.copyWith(status: ForgotPinStatus.loading));
    try {
      await _auth.resetPin(
        setupToken: state.setupToken,
        pin: state.newPin,
        dateOfBirth: state.dobIso.isNotEmpty ? state.dobIso : null,
      );
      emit(state.copyWith(
        step: ForgotPinStep.success,
        status: ForgotPinStatus.success,
      ));
    } on ApiException catch (e) {
      emit(state.copyWith(status: ForgotPinStatus.failure, error: e));
      emit(state.copyWith());
    } catch (_) {
      emit(state.copyWith(
        status: ForgotPinStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
      emit(state.copyWith());
    }
  }
}
