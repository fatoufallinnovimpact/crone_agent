import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_dimens.dart';

/// Familles de polices et styles de texte réutilisables.
class AppTextStyles {
  AppTextStyles._();

  static const String fontTitle = 'Nunito';
  static const String fontBody = 'DM Sans';

  static const TextStyle displayAmount = TextStyle(
    fontFamily: fontTitle,
    fontSize: AppDimens.font32,
    fontWeight: FontWeight.w800,
    color: AppColors.white,
  );

  static const TextStyle amountInput = TextStyle(
    fontFamily: fontTitle,
    fontSize: AppDimens.font40,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
  );

  static const TextStyle h1 = TextStyle(
    fontFamily: fontTitle,
    fontSize: AppDimens.font26,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static const TextStyle landingTitle = TextStyle(
    fontFamily: fontTitle,
    fontSize: AppDimens.font20,
    fontWeight: FontWeight.w600,
    height: AppDimens.lineHeightTitle,
    color: AppColors.textPrimary,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: fontTitle,
    fontSize: AppDimens.font20,
    fontWeight: FontWeight.bold,
    color: AppColors.primary,
  );

  static const TextStyle h3 = TextStyle(
    fontFamily: fontTitle,
    fontSize: AppDimens.font17,
    fontWeight: FontWeight.w700,
    color: AppColors.primary,
  );

  static const TextStyle welcome = TextStyle(
    fontFamily: fontTitle,
    fontWeight: FontWeight.w500,
    fontSize: AppDimens.font17,
    height: AppDimens.lineHeightTitle,
    color: AppColors.textPrimary,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontBody,
    fontSize: AppDimens.font15,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: fontBody,
    fontSize: AppDimens.font13,
    color: AppColors.textMuted,
  );

  static const TextStyle hint = TextStyle(
    fontFamily: fontBody,
    fontSize: AppDimens.font14,
    color: AppColors.textHint,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontBody,
    fontSize: AppDimens.font12,
    color: AppColors.textHint,
  );

  static const TextStyle button = TextStyle(
    fontFamily: fontBody,
    fontSize: AppDimens.font18,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle key = TextStyle(
    fontFamily: fontBody,
    fontSize: AppDimens.font22,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  static const TextStyle headerTitle = TextStyle(
    fontFamily: fontBody,
    fontSize: AppDimens.font16,
    fontWeight: FontWeight.bold,
    color: AppColors.white,
  );

  static const TextStyle headerSubtitle = TextStyle(
    fontFamily: fontBody,
    fontSize: AppDimens.font12,
    color: AppColors.headerSubtitle,
  );

  static const TextStyle cardLabelLight = TextStyle(
    fontFamily: fontBody,
    fontSize: AppDimens.font13,
    color: AppColors.whiteBg70,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontFamily: fontTitle,
    fontSize: AppDimens.font16,
    fontWeight: FontWeight.w700,
    color: AppColors.primary,
  );

  static const TextStyle tileTitle = TextStyle(
    fontFamily: fontBody,
    fontSize: AppDimens.font14,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle link = TextStyle(
    fontFamily: fontBody,
    fontSize: AppDimens.font14,
    color: AppColors.textHint,
  );
}
