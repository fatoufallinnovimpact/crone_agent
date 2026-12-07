/// Tous les endpoints de l'API Crone. Aucun chemin d'API ne doit être écrit
/// en dur dans les services, blocs ou widgets.
class ApiEndpoints {
  ApiEndpoints._();

  // ── Base ─────────────────────────────────────────────────────────────────
  static const String apiBase = 'https://crone-api.innovimpactdev.cloud/api/v1';

  // ── Auth (identique à Crone Marchand) ────────────────────────────────────
  static const String login = '/auth/login';
  static const String authUsersMe = '/auth/users/me';
  static const String authLoginBiometricChallenge =
      '/auth/login/biometric/challenge';
  static const String authLoginBiometric = '/auth/login/biometric';
  static const String authUsersMeSecurityBiometric =
      '/auth/users/me/security/biometric';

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
}
