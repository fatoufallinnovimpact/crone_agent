part of 'login_bloc.dart';

enum LoginStatus {
  editing,
  phoneSubmitted,
  loading,
  failure,
  accessDenied,
  biometricInfo,
  biometricOptIn,
  success,
}

class LoginState extends Equatable {
  const LoginState({
    this.phone = '',
    this.pin = '',
    this.agentName = '',
    this.status = LoginStatus.editing,
    this.error,
    this.infoKey,
    this.biometricType,
    this.biometricAvailable = false,
    this.biometricReady = false,
    this.preloadedHome,
  });

  /// Numéro local (9 chiffres, sans indicatif).
  final String phone;
  final String pin;
  final String agentName;
  final LoginStatus status;
  final ApiException? error;

  /// Clé de traduction d'un message d'information (biométrie, etc.).
  final String? infoKey;
  final BiometricType? biometricType;

  /// L'appareil supporte la biométrie.
  final bool biometricAvailable;

  /// Biométrie activée et identifiants présents : connexion possible.
  final bool biometricReady;

  /// Données de l'accueil préchargées pendant la connexion.
  final AgentHomeState? preloadedHome;

  bool get isPhoneValid => phone.length == AppConfig.phoneLength;
  bool get isLoading => status == LoginStatus.loading;
  bool get isLocked =>
      status == LoginStatus.loading ||
      status == LoginStatus.success ||
      status == LoginStatus.biometricOptIn;

  LoginState copyWith({
    String? phone,
    String? pin,
    String? agentName,
    LoginStatus? status,
    ApiException? error,
    String? infoKey,
    BiometricType? biometricType,
    bool? biometricAvailable,
    bool? biometricReady,
    AgentHomeState? preloadedHome,
  }) {
    return LoginState(
      phone: phone ?? this.phone,
      pin: pin ?? this.pin,
      agentName: agentName ?? this.agentName,
      status: status ?? LoginStatus.editing,
      error: error,
      infoKey: infoKey,
      biometricType: biometricType ?? this.biometricType,
      biometricAvailable: biometricAvailable ?? this.biometricAvailable,
      biometricReady: biometricReady ?? this.biometricReady,
      preloadedHome: preloadedHome ?? this.preloadedHome,
    );
  }

  @override
  List<Object?> get props => [
        phone,
        pin,
        agentName,
        status,
        error,
        infoKey,
        biometricType,
        biometricAvailable,
        biometricReady,
        preloadedHome,
      ];
}
