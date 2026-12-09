import 'package:flutter/material.dart';

/// Configuration fonctionnelle de l'application.
class AppConfig {
  AppConfig._();

  static const String appName = 'Crone Agent';

  // Réseau
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const String headerAccept = 'Accept';
  static const String headerContentType = 'Content-Type';
  static const String headerAuthorization = 'Authorization';
  static const String headerRefreshToken = 'X-Refresh-Token';
  static const String mimeJson = 'application/json';
  static const String defaultTokenType = 'Bearer';

  // Téléphone (Sénégal)
  static const String dialCode = '+221';
  static const String dialCodeDigits = '221';
  static const String countryFlag = '🇸🇳';
  static const int phoneLength = 9;

  // Sécurité
  static const int pinLength = 4;
  static const int biometricPublicKeyLength = 124;

  // Monnaie
  static const String currency = 'FCFA';
  static const String amountLocale = 'fr_FR';
  static const int maxAmountDigits = 9;
  static const List<int> quickAmounts = [1000, 5000, 10000, 25000, 50000];

  // Transactions & reçus
  static const int recentTransactionsLimit = 4;
  static const int transactionsPageSize = 20;
  static const String receiptChannelSms = 'SMS';
  static const String receiptChannelEmail = 'EMAIL';
  static const String mimePdf = 'application/pdf';
  static const String mimeMultipart = 'multipart/form-data';

  // eKYC (identique à Crone Marchand)
  static const String headerKycApiKey = 'X-API-KEY';
  static const String headerKycApiSecret = 'X-API-SECRET';
  static const String kycApiKey = 'ek_live_byAQYwHl21ME2YhB';
  static const String kycApiSecret = '0zmxxCrOmd3YwVfq88QkUCaLrfAk8tMdsLoX96tFaYg';
  static const String kycDefaultNationality = 'SN';
  static const String kycDocFront = 'ID_CARD_FRONT';
  static const String kycDocBack = 'ID_CARD_BACK';
  static const String kycDocSelfie = 'SELFIE';
  static const String kycCoreDocFront = 'CNI_RECTO';
  static const String kycCoreDocBack = 'CNI_VERSO';
  static const String kycCoreDocSelfie = 'SELFIE';
  static const String kycTargetLevelVerified = 'VERIFIED';
  static const Duration kycTimeout = Duration(seconds: 30);

  // Push notifications (même convention que Crone Marchand)
  static const String fcmUserTopicPrefix = 'crone_user_';
  static const String notificationChannelId = 'crone_high_importance';
  static const String notificationChannelName = 'Notifications Crone';
  static const String notificationChannelDescription =
      'Notifications importantes de Crone Agent';
  static const String notificationAndroidIcon = '@mipmap/ic_launcher';

  // Localisation
  static const String translationsPath = 'assets/translations';
  static const Locale fallbackLocale = Locale('fr');
  static const List<Locale> supportedLocales = [Locale('fr'), Locale('en')];

  // Timings
  static const Duration splashMinDuration = Duration(milliseconds: 1800);
  static const Duration pinSubmitDelay = Duration(milliseconds: 80);
  static const Duration biometricAutoTriggerDelay = Duration(milliseconds: 300);
  static const Duration biometricPromptDelay = Duration(milliseconds: 80);
  static const Duration fadeTransition = Duration(milliseconds: 300);
  static const Duration slideTransition = Duration(milliseconds: 400);
  static const Duration switcherDuration = Duration(milliseconds: 200);
  static const Duration liveRefreshInterval = Duration(seconds: 10);
}
