import 'dart:io';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/biometric/biometric_service.dart';
import '../../../../core/network/api_exception.dart';
import '../../../auth/data/models/user_profile_model.dart';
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

class AgentAvatarUploadRequested extends AgentProfileEvent {
  const AgentAvatarUploadRequested(this.file);
  final File file;
  @override
  List<Object?> get props => [file.path];
}

class AgentAvatarDeleteRequested extends AgentProfileEvent {
  const AgentAvatarDeleteRequested();
}

class AgentPersonalInfoSaved extends AgentProfileEvent {
  const AgentPersonalInfoSaved({
    required this.firstName,
    required this.lastName,
    this.email,
    this.gender,
    this.dateOfBirth,
    this.address,
    this.country,
    this.preferredLanguage,
  });

  final String firstName;
  final String lastName;
  final String? email;
  final String? gender;
  final String? dateOfBirth;
  final String? address;
  final String? country;
  final String? preferredLanguage;

  @override
  List<Object?> get props => [
        firstName,
        lastName,
        email,
        gender,
        dateOfBirth,
        address,
        country,
        preferredLanguage,
      ];
}

class AgentLanguageUpdated extends AgentProfileEvent {
  const AgentLanguageUpdated(this.languageCode);
  final String languageCode;
  @override
  List<Object?> get props => [languageCode];
}

class AgentBiometricToggled extends AgentProfileEvent {
  const AgentBiometricToggled({required this.enabled, this.pin});
  final bool enabled;
  final String? pin;
  @override
  List<Object?> get props => [enabled, pin];
}

class AgentLogoutRequested extends AgentProfileEvent {
  const AgentLogoutRequested();
}

// ── State ────────────────────────────────────────────────────────────────────
enum AgentProfileStatus { idle, busy, success, failure, loggedOut }

class AgentProfileState extends Equatable {
  const AgentProfileState({
    this.biometricAvailable = false,
    this.biometricEnabled = false,
    this.biometricType,
    this.avatarBytes,
    this.isAvatarBusy = false,
    this.status = AgentProfileStatus.idle,
    this.successMessageKey,
    this.updatedUser,
    this.error,
  });

  final bool biometricAvailable;
  final bool biometricEnabled;
  final BiometricType? biometricType;
  final Uint8List? avatarBytes;
  final bool isAvatarBusy;
  final AgentProfileStatus status;
  final String? successMessageKey;
  final UserProfileModel? updatedUser;
  final ApiException? error;

  bool get isBusy => status == AgentProfileStatus.busy;

  AgentProfileState copyWith({
    bool? biometricAvailable,
    bool? biometricEnabled,
    BiometricType? biometricType,
    Uint8List? avatarBytes,
    bool clearAvatar = false,
    bool? isAvatarBusy,
    AgentProfileStatus? status,
    String? successMessageKey,
    UserProfileModel? updatedUser,
    ApiException? error,
  }) {
    return AgentProfileState(
      biometricAvailable: biometricAvailable ?? this.biometricAvailable,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      biometricType: biometricType ?? this.biometricType,
      avatarBytes: clearAvatar ? null : (avatarBytes ?? this.avatarBytes),
      isAvatarBusy: isAvatarBusy ?? this.isAvatarBusy,
      status: status ?? AgentProfileStatus.idle,
      successMessageKey: successMessageKey,
      updatedUser: updatedUser,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
        biometricAvailable,
        biometricEnabled,
        biometricType,
        avatarBytes,
        isAvatarBusy,
        status,
        successMessageKey,
        updatedUser,
        error,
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
    on<AgentAvatarUploadRequested>(_onUploadAvatar);
    on<AgentAvatarDeleteRequested>(_onDeleteAvatar);
    on<AgentPersonalInfoSaved>(_onSavePersonalInfo);
    on<AgentLanguageUpdated>(_onUpdateLanguage);
    on<AgentBiometricToggled>(_onBiometricToggled);
    on<AgentLogoutRequested>(_onLogout);
  }

  final AuthRepository _auth;
  final BiometricService _biometric;

  Future<void> _onStarted(
    AgentProfileStarted event,
    Emitter<AgentProfileState> emit,
  ) async {
    final results = await Future.wait([
      _biometric.canCheckBiometrics(),
      _biometric.isBiometricEnabled(),
      _biometric.getPrimaryBiometricType(),
      _auth.getAvatarBytes().catchError((_) => null),
    ]);
    emit(state.copyWith(
      biometricAvailable: results[0] as bool,
      biometricEnabled: results[1] as bool,
      biometricType: results[2] as BiometricType?,
      avatarBytes: results[3] as Uint8List?,
    ));
  }

  Future<void> _onUploadAvatar(
    AgentAvatarUploadRequested event,
    Emitter<AgentProfileState> emit,
  ) async {
    emit(state.copyWith(isAvatarBusy: true));
    try {
      await _auth.uploadAvatar(event.file);
      final bytes = await event.file.readAsBytes();
      emit(state.copyWith(
        avatarBytes: bytes,
        isAvatarBusy: false,
        status: AgentProfileStatus.success,
        successMessageKey: 'profile.avatar_updated',
      ));
      emit(state.copyWith());
    } on ApiException catch (e) {
      emit(state.copyWith(
        isAvatarBusy: false,
        status: AgentProfileStatus.failure,
        error: e,
      ));
      emit(state.copyWith());
    } catch (_) {
      emit(state.copyWith(
        isAvatarBusy: false,
        status: AgentProfileStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
      emit(state.copyWith());
    }
  }

  Future<void> _onDeleteAvatar(
    AgentAvatarDeleteRequested event,
    Emitter<AgentProfileState> emit,
  ) async {
    emit(state.copyWith(isAvatarBusy: true));
    try {
      await _auth.deleteAvatar();
      emit(state.copyWith(
        clearAvatar: true,
        isAvatarBusy: false,
        status: AgentProfileStatus.success,
        successMessageKey: 'profile.avatar_deleted',
      ));
      emit(state.copyWith());
    } on ApiException catch (e) {
      emit(state.copyWith(
        isAvatarBusy: false,
        status: AgentProfileStatus.failure,
        error: e,
      ));
      emit(state.copyWith());
    } catch (_) {
      emit(state.copyWith(
        isAvatarBusy: false,
        status: AgentProfileStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
      emit(state.copyWith());
    }
  }

  Future<void> _onSavePersonalInfo(
    AgentPersonalInfoSaved event,
    Emitter<AgentProfileState> emit,
  ) async {
    emit(state.copyWith(status: AgentProfileStatus.busy));
    try {
      final updated = await _auth.updateCurrentUser(
        firstName: event.firstName,
        lastName: event.lastName,
        email: event.email,
        gender: event.gender,
        dateOfBirth: event.dateOfBirth,
        address: event.address,
        country: event.country,
        preferredLanguage: event.preferredLanguage,
      );
      emit(state.copyWith(
        status: AgentProfileStatus.success,
        successMessageKey: 'profile.info_updated',
        updatedUser: updated,
      ));
      emit(state.copyWith());
    } on ApiException catch (e) {
      emit(state.copyWith(status: AgentProfileStatus.failure, error: e));
      emit(state.copyWith());
    } catch (_) {
      emit(state.copyWith(
        status: AgentProfileStatus.failure,
        error: const ApiException.key('errors.unknown'),
      ));
      emit(state.copyWith());
    }
  }

  Future<void> _onUpdateLanguage(
    AgentLanguageUpdated event,
    Emitter<AgentProfileState> emit,
  ) async {
    try {
      await _auth.updatePreferences(preferredLanguage: event.languageCode);
      emit(state.copyWith(
        status: AgentProfileStatus.success,
        successMessageKey: 'profile.language_updated',
      ));
      emit(state.copyWith());
    } on ApiException catch (e) {
      emit(state.copyWith(status: AgentProfileStatus.failure, error: e));
      emit(state.copyWith());
    } catch (_) {}
  }

  Future<void> _onBiometricToggled(
    AgentBiometricToggled event,
    Emitter<AgentProfileState> emit,
  ) async {
    if (event.enabled && event.pin != null && event.pin!.isNotEmpty) {
      await _auth.enableBiometric(event.pin!);
    } else {
      await _biometric.setBiometricEnabled(event.enabled);
    }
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
