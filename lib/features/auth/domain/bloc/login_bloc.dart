import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/biometric/biometric_service.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../../../agent/data/repositories/agent_repository.dart';
import '../../../agent/domain/bloc/agent_home_bloc.dart';
import '../../data/repositories/auth_repository.dart';

part 'login_event.dart';
part 'login_state.dart';

/// Authentification agent : numéro → PIN (ou biométrie). Pas d'inscription.
class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc({
    required AuthRepository authRepository,
    required BiometricService biometricService,
    AgentRepository? agentRepository,
  })  : _auth = authRepository,
        _biometric = biometricService,
        _agent = agentRepository,
        super(const LoginState()) {
    on<LoginStarted>(_onStarted);
    on<LoginPhoneDigitPressed>(_onPhoneDigit);
    on<LoginPhoneDeletePressed>(_onPhoneDelete);
    on<LoginPhoneSubmitted>(_onPhoneSubmitted);
    on<LoginPhoneEditRequested>(_onPhoneEdit);
    on<LoginPinDigitPressed>(_onPinDigit);
    on<LoginPinDeletePressed>(_onPinDelete);
    on<LoginBiometricRequested>(_onBiometricRequested);
    on<LoginBiometricOptInAnswered>(_onOptInAnswered);
  }

  final AuthRepository _auth;
  final BiometricService _biometric;
  final AgentRepository? _agent;
  bool _autoTriggered = false;

  Future<void> _onStarted(LoginStarted event, Emitter<LoginState> emit) async {
    final savedPhone = await _auth.getSavedPhone();
    final savedName = await _auth.getSavedAgentName();
    final available = await _biometric.canCheckBiometrics();
    final type = await _biometric.getPrimaryBiometricType();
    final ready = available &&
        await _biometric.isBiometricEnabled() &&
        await _biometric.hasBiometricCredentials();

    emit(state.copyWith(
      phone: savedPhone != null ? Formatters.toLocalPhone(savedPhone) : state.phone,
      agentName: savedName ?? state.agentName,
      biometricAvailable: available,
      biometricReady: ready,
      biometricType: type,
      status: state.status,
    ));

    final reason = event.biometricReason;
    if (event.autoTriggerBiometric && ready && !_autoTriggered && reason != null) {
      _autoTriggered = true;
      await Future.delayed(AppConfig.biometricAutoTriggerDelay);
      if (state.pin.isEmpty && !state.isLocked) {
        add(LoginBiometricRequested(reason));
      }
    }
  }

  void _onPhoneDigit(LoginPhoneDigitPressed event, Emitter<LoginState> emit) {
    if (state.phone.length >= AppConfig.phoneLength) return;
    emit(state.copyWith(phone: state.phone + event.digit));
  }

  void _onPhoneDelete(LoginPhoneDeletePressed event, Emitter<LoginState> emit) {
    if (state.phone.isEmpty) return;
    emit(state.copyWith(phone: state.phone.substring(0, state.phone.length - 1)));
  }

  Future<void> _onPhoneSubmitted(
    LoginPhoneSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    if (!state.isPhoneValid) return;
    final full = Formatters.fullPhone(state.phone);
    final previous = await _auth.getSavedPhone();
    await _auth.savePhone(full);
    // Nouveau numéro : on oublie le nom de l'agent précédent.
    final name = previous == full ? state.agentName : '';
    emit(state.copyWith(pin: '', agentName: name, status: LoginStatus.phoneSubmitted));
    emit(state.copyWith());
  }

  void _onPhoneEdit(LoginPhoneEditRequested event, Emitter<LoginState> emit) {
    _biometric.stopAuthentication();
    emit(state.copyWith(pin: ''));
  }

  Future<void> _onPinDigit(
    LoginPinDigitPressed event,
    Emitter<LoginState> emit,
  ) async {
    if (state.isLocked || state.pin.length >= AppConfig.pinLength) return;
    final pin = state.pin + event.digit;
    emit(state.copyWith(pin: pin));
    if (pin.length == AppConfig.pinLength) {
      await Future.delayed(AppConfig.pinSubmitDelay);
      await _loginWithPin(pin, emit);
    }
  }

  void _onPinDelete(LoginPinDeletePressed event, Emitter<LoginState> emit) {
    if (state.isLocked || state.pin.isEmpty) return;
    emit(state.copyWith(pin: state.pin.substring(0, state.pin.length - 1)));
  }

  Future<void> _loginWithPin(String pin, Emitter<LoginState> emit) async {
    emit(state.copyWith(status: LoginStatus.loading));
    try {
      final profile = await _auth.loginWithPin(
        phone: Formatters.fullPhone(state.phone),
        pin: pin,
      );
      await _biometric.stopAuthentication();
      final preloaded = _agent != null
          ? await AgentHomeBloc.preload(
              authRepository: _auth,
              agentRepository: _agent,
              preloadedUser: profile,
            )
          : null;
      final prompt = state.biometricAvailable &&
          await _biometric.shouldPromptBiometricOptIn();
      emit(state.copyWith(
        agentName: profile.fullName,
        preloadedHome: preloaded,
        status: prompt ? LoginStatus.biometricOptIn : LoginStatus.success,
      ));
    } on AgentAccessDeniedException {
      emit(state.copyWith(pin: '', status: LoginStatus.accessDenied));
    } on ApiException catch (e) {
      emit(state.copyWith(pin: '', status: LoginStatus.failure, error: e));
    } catch (_) {
      emit(state.copyWith(
        pin: '',
        status: LoginStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
    }
  }

  Future<void> _onBiometricRequested(
    LoginBiometricRequested event,
    Emitter<LoginState> emit,
  ) async {
    if (state.isLocked) return;

    if (!state.biometricAvailable) {
      _emitInfo(emit, 'auth.biometric_unavailable');
      return;
    }
    if (!state.biometricReady) {
      _emitInfo(emit, 'auth.biometric_pin_first');
      return;
    }

    emit(state.copyWith(pin: '', status: LoginStatus.loading));
    try {
      final profile = await _auth.loginWithBiometric(
        phone: Formatters.fullPhone(state.phone),
        reason: event.reason,
      );
      await _biometric.stopAuthentication();
      final preloaded = _agent != null
          ? await AgentHomeBloc.preload(
              authRepository: _auth,
              agentRepository: _agent,
              preloadedUser: profile,
            )
          : null;
      emit(state.copyWith(
        agentName: profile.fullName,
        preloadedHome: preloaded,
        status: LoginStatus.success,
      ));
    } on BiometricCancelledException {
      emit(state.copyWith());
    } on AgentAccessDeniedException {
      emit(state.copyWith(status: LoginStatus.accessDenied));
    } on ApiException catch (e) {
      emit(state.copyWith(status: LoginStatus.failure, error: e));
    } catch (_) {
      emit(state.copyWith(
        status: LoginStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
    }
  }

  Future<void> _onOptInAnswered(
    LoginBiometricOptInAnswered event,
    Emitter<LoginState> emit,
  ) async {
    if (event.accepted) {
      await _auth.enableBiometric(state.pin);
    } else {
      await _auth.declineBiometric();
    }
    emit(state.copyWith(status: LoginStatus.success));
  }

  void _emitInfo(Emitter<LoginState> emit, String key) {
    emit(state.copyWith(status: LoginStatus.biometricInfo, infoKey: key));
    emit(state.copyWith());
  }

  @override
  Future<void> close() {
    _biometric.stopAuthentication();
    return super.close();
  }
}
