part of 'login_bloc.dart';

sealed class LoginEvent extends Equatable {
  const LoginEvent();
  @override
  List<Object?> get props => [];
}

/// Initialise la page PIN (numéro / nom mémorisés, biométrie disponible).
class LoginStarted extends LoginEvent {
  const LoginStarted({this.autoTriggerBiometric = false, this.biometricReason});
  final bool autoTriggerBiometric;
  final String? biometricReason;
  @override
  List<Object?> get props => [autoTriggerBiometric, biometricReason];
}

class LoginPhoneDigitPressed extends LoginEvent {
  const LoginPhoneDigitPressed(this.digit);
  final String digit;
  @override
  List<Object?> get props => [digit];
}

class LoginPhoneDeletePressed extends LoginEvent {
  const LoginPhoneDeletePressed();
}

class LoginPhoneSubmitted extends LoginEvent {
  const LoginPhoneSubmitted();
}

class LoginPinDigitPressed extends LoginEvent {
  const LoginPinDigitPressed(this.digit);
  final String digit;
  @override
  List<Object?> get props => [digit];
}

class LoginPinDeletePressed extends LoginEvent {
  const LoginPinDeletePressed();
}

class LoginBiometricRequested extends LoginEvent {
  const LoginBiometricRequested(this.reason);
  final String reason;
  @override
  List<Object?> get props => [reason];
}

class LoginBiometricOptInAnswered extends LoginEvent {
  const LoginBiometricOptInAnswered({required this.accepted});
  final bool accepted;
  @override
  List<Object?> get props => [accepted];
}

/// Retour à la saisie du numéro depuis la page PIN.
class LoginPhoneEditRequested extends LoginEvent {
  const LoginPhoneEditRequested();
}
