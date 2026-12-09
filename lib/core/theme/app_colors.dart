import 'package:flutter/material.dart';

/// Palette Crone (identique à Crone Marchand & Crone Particulier).
/// Aucune couleur ne doit être déclarée en dur ailleurs dans l'application.
class AppColors {
  AppColors._();

  // ── Palette de base ──────────────────────────────────────────────────────
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color transparent = Color(0x00000000);

  static const Color primary = Color(0xFF1A1B5E); // bleu marine principal
  static const Color navy = Color(0xFF1E2A6E);
  static const Color navyDark = Color(0xFF13205A);
  static const Color navyLight = Color(0xFF2E3F9E);

  static const Color green = Color(0xFF7EC820); // vert principal
  static const Color greenDark = Color(0xFF5EA000);
  static const Color greenDeep = Color(0xFF486D00);
  static const Color greenLight = Color(0xFFA8E040);
  static const Color greenGradientStart = Color(0xFFBBE55A);
  static const Color accent = green;

  static const Color background = Color(0xFFF7F8FC);
  static const Color danger = Color(0xFFE04040);
  static const Color warning = Color(0xFFF5A623);
  static const Color amber = Color(0xFFFFB020);

  // ── Textes ───────────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF1A1E3A);
  static const Color textSecondary = Color(0xFF4A528B);
  static const Color textHint = Color(0xFF8890BB);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color greyMedium = Color(0xFF6C7278);
  static const Color grey = Color(0xFF8B92A3);
  static const Color greyLight = Color(0xFFECEAEB);
  static const Color dialCode = Color(0xFF333333);

  // ── Bordures / séparateurs ───────────────────────────────────────────────
  static const Color pinBorder = Color(0xFFCBD5E1);
  static const Color keyboardBorder = Color(0xFFDEE8EE);
  static const Color divider = Color(0xFFF3F4F6);
  static const Color dividerLight = Color(0xFFE0E9F3);
  static const Color buttonDisabled = Color(0xFFE0E0E0);

  // ── Fonds & overlays ─────────────────────────────────────────────────────
  static const Color cardLight = Color(0xFFF9FAFB);
  static const Color successItemBg = Color(0xFFF2F6FB);
  static const Color primaryLight = Color(0xFFEEF0FB);
  static const Color overlayDark = Color(0x80000000);
  static const Color shadowLight = Color(0x1F000000);
  static const Color shadowSoft = Color(0x0D000000);

  // ── Opacités récurrentes ─────────────────────────────────────────────────
  static const Color greenBg15 = Color(0x267EC820);
  static const Color greenBg8 = Color(0x147EC820);
  static const Color selectedCardBg = Color(0x33D9E89B);
  static const Color whiteBg10 = Color(0x1AFFFFFF);
  static const Color whiteBg20 = Color(0x33FFFFFF);
  static const Color whiteBg70 = Color(0xB3FFFFFF);
  static const Color navyLightBg10 = Color(0x1A2E3F9E);
  static const Color amberBg15 = Color(0x26FFB020);
  static const Color dangerBg8 = Color(0x14E04040);
  static const Color dangerBg12 = Color(0x1FE04040);
  static const Color dangerBorderLight = Color(0x14FA0A28);

  // ── OTP, PIN modal & appareils (identiques à Crone Marchand) ─────────────
  static const Color textDark = Color(0xFF212121);
  static const Color successStep = Color(0xFF111827);
  static const Color otpActiveBg = Color(0x80D9E89B);
  static const Color waButtonBg = Color(0x33D9E89B);
  static const Color waButtonBorder = Color(0x1AD9E89B);
  static const Color smsButtonBg = Color(0x142C7BE5);
  static const Color smsButtonBorder = Color(0x0A2C7BE5);
  static const Color pinKeyBg = Color(0xFFF8FAFC);
  static const Color pinDotBorder = Color(0xFFCBCBCB);
  static const Color recapDivider = Color(0xFFF1F2F6);
  static const Color sandglassBg = Color(0x14F5A623);
  static const Color deviceCurrentBg = Color(0x140360A5);
  static const Color deviceOtherBg = Color(0xFFF0F0F0);

  // ── KYC (identiques à Crone Marchand) ────────────────────────────────────
  static const Color kycIconBg = Color(0xFFE6F1FB);
  static const Color kycIconBlue = Color(0xFF0360A5);
  static const Color kycScannerBg = Color(0xFF333333);
  static const Color kycCaptureInner = Color(0xFFDCD5D8);
  static const Color pendingCircleOuter = Color(0x267EC820);
  static const Color pendingCardBg = Color(0x1AFFFFFF);
  static const Color pendingSubtitle = Color(0xFFB8C0E0);

  // ── Tokens sémantiques ───────────────────────────────────────────────────
  static const Color headerBg = primary;
  static const Color headerSubtitle = textHint;
  static const Color headerIconBg = whiteBg10;

  // Profil & badges KYC (identiques à Crone Marchand)
  static const Color profileHeaderBg = primary;
  static const Color profileAvatarBg = green;
  static const Color profileAvatarText = primary;
  static const Color profileBadgeBg = whiteBg10;
  static const Color profileBadgeText = textHint;
  static const Color profileVerifiedBg = green;
  static const Color profileVerifiedText = primary;
  static const Color profileUnverifiedBg = whiteBg10;
  static const Color profileUnverifiedText = grey;

  static const Color cashIn = greenDark; // crédit wallet client
  static const Color cashInBg = greenBg15;
  static const Color cashOut = navyLight; // débit wallet client
  static const Color cashOutBg = navyLightBg10;
  static const Color commission = amber;
  static const Color commissionBg = amberBg15;

  static const Color pinDotEmpty = keyboardBorder;
  static const Color pinDotFilled = accent;
  static const Color keyBg = white;

  static const Color snackInfo = primary;
  static const Color snackError = danger;
  static const Color snackSuccess = greenDark;

  // ── Dégradés ─────────────────────────────────────────────────────────────
  static const List<Color> balanceGradient = [navyLight, primary];
  static const List<Color> successGradient = [greenGradientStart, green];
}
