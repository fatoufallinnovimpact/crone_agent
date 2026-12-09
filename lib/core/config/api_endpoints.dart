/// Tous les endpoints de l'API Crone. Aucun chemin d'API ne doit être écrit
/// en dur dans les services, blocs ou widgets.
class ApiEndpoints {
  ApiEndpoints._();

  // ── Base ─────────────────────────────────────────────────────────────────
  static const String apiBase = 'https://crone-api.innovimpactdev.cloud/api/v1';

  // ── Auth & Utilisateur (identique à Crone Marchand) ──────────────────────
  static const String login = '/auth/login';
  static const String authRefresh = '/auth/refresh';
  static const String authOtpRequest = '/auth/otp/request';
  static const String authOtpVerify = '/auth/otp/verify';
  static const String authPin = '/auth/pin';
  static const String logout = '/auth/logout';
  static const String authUsersMe = '/auth/users/me';
  static const String authUsersMeAvatar = '/auth/users/me/avatar';
  static const String authUsersMePreferences = '/auth/users/me/preferences';
  static const String authUsersMeSessions = '/auth/users/me/sessions';
  static String authUsersMeSessionRevoke(String sessionId) =>
      '/auth/users/me/sessions/$sessionId/revoke';
  static const String authLoginBiometricChallenge =
      '/auth/login/biometric/challenge';
  static const String authLoginBiometric = '/auth/login/biometric';
  static const String authUsersMeSecurityBiometric =
      '/auth/users/me/security/biometric';
  static const String authUsersMeSecurityPin = '/auth/users/me/security/pin';
  static const String authPhoneChangeInitiate = '/auth/users/me/phone/initiate';
  static const String authPhoneChangeConfirm = '/auth/users/me/phone/confirm';

  // ── Comptes ──────────────────────────────────────────────────────────────
  static const String accountsMe = '/accounts/me';
  static String accountDetail(String accountId) => '/accounts/$accountId';

  // ── Agents ───────────────────────────────────────────────────────────────
  static const String agentsMe = '/agents/me';
  static const String agentsMeCommissions = '/agents/me/commissions';
  static const String agentsCashOut = '/agents/cash-out';
  static const String agentsCashIn = '/agents/cash-in';

  // ── QR Code ──────────────────────────────────────────────────────────────
  static const String qrScan = '/qr/scan';

  // ── Transactions & Reçus ─────────────────────────────────────────────────
  static const String transactions = '/transactions';
  static String transactionDetail(String id) => '/transactions/$id';
  static String transactionReceipt(String id) => '/transactions/$id/receipt';
  static String transactionReceiptSend(String id) =>
      '/transactions/$id/receipt/send';

  // ── Notifications ────────────────────────────────────────────────────────
  static const String notifications = '/notifications';
  static String notificationMarkRead(String id) => '/notifications/$id/read';

  // ── eKYC & Core Banking KYC ──────────────────────────────────────────────
  static const String coreKycDocuments = '/kyc/documents';
  static const String coreKycSubmit = '/kyc/submit';
  static const String kycBase = 'https://ekyc.innovimpactdev.cloud';
  static const String kycSubmissions = '/api/v1/kyc/submissions';
  static String kycDocuments(String submissionId) =>
      '/api/v1/kyc/submissions/$submissionId/documents';
  static String kycSubmit(String submissionId) =>
      '/api/v1/kyc/submissions/$submissionId/submit';
}
