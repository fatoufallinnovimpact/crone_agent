import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/cash_operation_result_model.dart';
import '../../data/models/cash_operation_type.dart';
import '../../data/models/qr_scan_result_model.dart';
import '../../data/repositories/agent_repository.dart';

// ── Events ───────────────────────────────────────────────────────────────────
sealed class CashOperationEvent extends Equatable {
  const CashOperationEvent();
  @override
  List<Object?> get props => [];
}

class CashOpDigitPressed extends CashOperationEvent {
  const CashOpDigitPressed(this.digit);
  final String digit;
  @override
  List<Object?> get props => [digit];
}

class CashOpDeletePressed extends CashOperationEvent {
  const CashOpDeletePressed();
}

class CashOpQuickAmountSelected extends CashOperationEvent {
  const CashOpQuickAmountSelected(this.amount);
  final int amount;
  @override
  List<Object?> get props => [amount];
}

class CashOpNextStepPressed extends CashOperationEvent {
  const CashOpNextStepPressed();
}

class CashOpBackStepPressed extends CashOperationEvent {
  const CashOpBackStepPressed();
}

// ── State ────────────────────────────────────────────────────────────────────
enum CashOpStep { phone, amount, pin }

enum CashOpStatus { editing, submitting, success, failure }

class CashOperationState extends Equatable {
  const CashOperationState({
    required this.type,
    required this.step,
    this.qrResult,
    this.clientPhone = '',
    this.amountDigits = '',
    this.agentPin = '',
    this.idempotencyKey = '',
    this.status = CashOpStatus.editing,
    this.result,
    this.error,
  });

  final CashOperationType type;
  final CashOpStep step;

  /// Non nul si l'agent a scanné le QR code client (mode QR uniquement).
  /// Nul si l'agent a choisi la saisie manuelle du numéro (mode téléphone uniquement).
  final QrScanResultModel? qrResult;

  /// 9 chiffres locaux (sans +221), utilisé uniquement en mode téléphone.
  final String clientPhone;
  final String amountDigits;
  final String agentPin;
  final String idempotencyKey;
  final CashOpStatus status;
  final CashOperationResultModel? result;
  final ApiException? error;

  bool get isQrMode => qrResult != null;
  int get amount => int.tryParse(amountDigits) ?? 0;
  bool get isPhoneValid => clientPhone.length == AppConfig.phoneLength;
  bool get isAmountValid => amount > 0;
  bool get isSubmitting => status == CashOpStatus.submitting;

  int get totalSteps => isQrMode ? 2 : 3;
  int get stepNumber {
    if (isQrMode) {
      return step == CashOpStep.amount ? 1 : 2;
    }
    return step.index + 1;
  }

  /// Libellé client affiché dans le récapitulatif (nom du QR ou numéro saisi).
  String get clientSummaryLabel {
    if (isQrMode) {
      final name = qrResult!.displayName;
      if (name != null && name.isNotEmpty) return name;
      final masked = qrResult!.phoneMasked ?? qrResult!.phone;
      if (masked != null && masked.isNotEmpty) return masked;
      return qrResult!.token;
    }
    return Formatters.fullPhone(clientPhone);
  }

  CashOperationState copyWith({
    CashOpStep? step,
    String? clientPhone,
    String? amountDigits,
    String? agentPin,
    String? idempotencyKey,
    CashOpStatus? status,
    CashOperationResultModel? result,
    ApiException? error,
  }) {
    return CashOperationState(
      type: type,
      qrResult: qrResult,
      step: step ?? this.step,
      clientPhone: clientPhone ?? this.clientPhone,
      amountDigits: amountDigits ?? this.amountDigits,
      agentPin: agentPin ?? this.agentPin,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      status: status ?? CashOpStatus.editing,
      result: result ?? this.result,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
        type,
        qrResult,
        step,
        clientPhone,
        amountDigits,
        agentPin,
        idempotencyKey,
        status,
        result,
        error,
      ];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────
/// Orchestre le flux Cash-in / Cash-out :
/// - Mode QR (`qrResult != null`) : Montant → PIN (envoie uniquement `customerQr` / `customerCode`)
/// - Mode téléphone (`qrResult == null`) : Téléphone → Montant → PIN (envoie uniquement `customerPhone`)
class CashOperationBloc extends Bloc<CashOperationEvent, CashOperationState> {
  CashOperationBloc({
    required CashOperationType type,
    required AgentRepository agentRepository,
    QrScanResultModel? qrResult,
  })  : _repo = agentRepository,
        super(
          CashOperationState(
            type: type,
            qrResult: qrResult,
            step: qrResult != null ? CashOpStep.amount : CashOpStep.phone,
          ),
        ) {
    on<CashOpDigitPressed>(_onDigit);
    on<CashOpDeletePressed>(_onDelete);
    on<CashOpQuickAmountSelected>(_onQuickAmount);
    on<CashOpNextStepPressed>(_onNext);
    on<CashOpBackStepPressed>(_onBack);
  }

  final AgentRepository _repo;
  final Random _random = Random.secure();

  String _generateIdempotencyKey() {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final rand = _random.nextInt(1 << 31).toRadixString(36);
    return '${state.type.i18nPrefix}-$ts-$rand';
  }

  Future<void> _onDigit(
    CashOpDigitPressed event,
    Emitter<CashOperationState> emit,
  ) async {
    if (state.isSubmitting) return;
    if (state.step == CashOpStep.phone) {
      if (state.clientPhone.length >= AppConfig.phoneLength) return;
      emit(state.copyWith(
        clientPhone: state.clientPhone + event.digit,
        idempotencyKey: '',
      ));
    } else if (state.step == CashOpStep.amount) {
      if (state.amountDigits.length >= AppConfig.maxAmountDigits) return;
      if (state.amountDigits.isEmpty && event.digit == '0') return;
      emit(state.copyWith(
        amountDigits: state.amountDigits + event.digit,
        idempotencyKey: '',
      ));
    } else if (state.step == CashOpStep.pin) {
      if (state.agentPin.length >= AppConfig.pinLength) return;
      final pin = state.agentPin + event.digit;
      emit(state.copyWith(agentPin: pin));
      if (pin.length == AppConfig.pinLength) {
        await Future.delayed(AppConfig.pinSubmitDelay);
        await _submit(pin, emit);
      }
    }
  }

  void _onDelete(CashOpDeletePressed event, Emitter<CashOperationState> emit) {
    if (state.isSubmitting) return;
    if (state.step == CashOpStep.phone && state.clientPhone.isNotEmpty) {
      emit(state.copyWith(
        clientPhone:
            state.clientPhone.substring(0, state.clientPhone.length - 1),
        idempotencyKey: '',
      ));
    } else if (state.step == CashOpStep.amount &&
        state.amountDigits.isNotEmpty) {
      emit(state.copyWith(
        amountDigits:
            state.amountDigits.substring(0, state.amountDigits.length - 1),
        idempotencyKey: '',
      ));
    } else if (state.step == CashOpStep.pin && state.agentPin.isNotEmpty) {
      emit(state.copyWith(
        agentPin: state.agentPin.substring(0, state.agentPin.length - 1),
      ));
    }
  }

  void _onQuickAmount(
    CashOpQuickAmountSelected event,
    Emitter<CashOperationState> emit,
  ) {
    if (state.isSubmitting) return;
    emit(state.copyWith(
      amountDigits: event.amount.toString(),
      idempotencyKey: '',
    ));
  }

  void _onNext(CashOpNextStepPressed event, Emitter<CashOperationState> emit) {
    if (state.step == CashOpStep.phone && state.isPhoneValid) {
      emit(state.copyWith(step: CashOpStep.amount));
    } else if (state.step == CashOpStep.amount && state.isAmountValid) {
      final key = state.idempotencyKey.isNotEmpty
          ? state.idempotencyKey
          : _generateIdempotencyKey();
      emit(state.copyWith(
        step: CashOpStep.pin,
        agentPin: '',
        idempotencyKey: key,
      ));
    }
  }

  void _onBack(CashOpBackStepPressed event, Emitter<CashOperationState> emit) {
    if (state.isSubmitting) return;
    if (state.step == CashOpStep.pin) {
      emit(state.copyWith(step: CashOpStep.amount, agentPin: ''));
    } else if (state.step == CashOpStep.amount && !state.isQrMode) {
      emit(state.copyWith(step: CashOpStep.phone));
    }
  }

  Future<void> _submit(String pin, Emitter<CashOperationState> emit) async {
    final key = state.idempotencyKey.isNotEmpty
        ? state.idempotencyKey
        : _generateIdempotencyKey();
    emit(state.copyWith(
      status: CashOpStatus.submitting,
      idempotencyKey: key,
    ));
    try {
      final result = await _repo.submitCashOperation(
        type: state.type,
        customerPhone:
            state.isQrMode ? null : Formatters.fullPhone(state.clientPhone),
        customerToken: state.isQrMode ? state.qrResult!.token : null,
        amount: state.amount,
        idempotencyKey: key,
        agentPin: pin,
      );
      emit(state.copyWith(status: CashOpStatus.success, result: result));
    } on ApiException catch (e) {
      emit(state.copyWith(
        agentPin: '',
        status: CashOpStatus.failure,
        error: e,
      ));
      emit(state.copyWith(agentPin: ''));
    } catch (_) {
      emit(state.copyWith(
        agentPin: '',
        status: CashOpStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
      emit(state.copyWith(agentPin: ''));
    }
  }
}
