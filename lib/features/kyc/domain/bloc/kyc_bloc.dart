import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/models/kyc_submission_model.dart';
import '../../data/repositories/kyc_repository.dart';

// ── Events ───────────────────────────────────────────────────────────────────
sealed class KycEvent extends Equatable {
  const KycEvent();
  @override
  List<Object?> get props => [];
}

class KycSubmitted extends KycEvent {
  const KycSubmitted({
    required this.externalUserId,
    required this.firstName,
    required this.lastName,
    required this.dateOfBirth,
    required this.documentNumber,
    required this.rectoPath,
    required this.versoPath,
    required this.selfiePath,
  });

  final String externalUserId;
  final String firstName;
  final String lastName;
  final String dateOfBirth;
  final String documentNumber;
  final String rectoPath;
  final String versoPath;
  final String selfiePath;

  @override
  List<Object?> get props => [
        externalUserId,
        firstName,
        lastName,
        dateOfBirth,
        documentNumber,
        rectoPath,
        versoPath,
        selfiePath,
      ];
}

// ── State ────────────────────────────────────────────────────────────────────
enum KycFlowStatus { idle, submitting, success, failure }

class KycState extends Equatable {
  const KycState({
    this.status = KycFlowStatus.idle,
    this.submission,
    this.error,
  });

  final KycFlowStatus status;
  final KycSubmissionModel? submission;
  final ApiException? error;

  bool get isSubmitting => status == KycFlowStatus.submitting;

  KycState copyWith({
    KycFlowStatus? status,
    KycSubmissionModel? submission,
    ApiException? error,
  }) {
    return KycState(
      status: status ?? this.status,
      submission: submission ?? this.submission,
      error: error,
    );
  }

  @override
  List<Object?> get props => [status, submission, error];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────
class KycBloc extends Bloc<KycEvent, KycState> {
  KycBloc({required this._repository}) : super(const KycState()) {
    on<KycSubmitted>(_onSubmitted);
  }

  final KycRepository _repository;

  Future<void> _onSubmitted(
    KycSubmitted event,
    Emitter<KycState> emit,
  ) async {
    emit(state.copyWith(status: KycFlowStatus.submitting));
    try {
      final result = await _repository.submitFullKyc(
        externalUserId: event.externalUserId,
        firstName: event.firstName,
        lastName: event.lastName,
        dateOfBirth: event.dateOfBirth,
        documentNumber: event.documentNumber,
        rectoPath: event.rectoPath,
        versoPath: event.versoPath,
        selfiePath: event.selfiePath,
      );
      emit(state.copyWith(status: KycFlowStatus.success, submission: result));
    } on ApiException catch (e) {
      emit(state.copyWith(status: KycFlowStatus.failure, error: e));
      emit(state.copyWith(status: KycFlowStatus.idle));
    } catch (_) {
      emit(state.copyWith(
        status: KycFlowStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
      emit(state.copyWith(status: KycFlowStatus.idle));
    }
  }
}
