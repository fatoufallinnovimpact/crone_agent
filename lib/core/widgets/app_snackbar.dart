import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../network/api_exception.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';

enum SnackType { info, error, success }

class AppSnackbar {
  AppSnackbar._();

  static void show(
    BuildContext context,
    String message, {
    SnackType type = SnackType.info,
  }) {
    final color = switch (type) {
      SnackType.info => AppColors.snackInfo,
      SnackType.error => AppColors.snackError,
      SnackType.success => AppColors.snackSuccess,
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.radius10),
          ),
        ),
      );
  }

  static void error(BuildContext context, ApiException e) =>
      show(context, resolve(e), type: SnackType.error);

  /// Message serveur prioritaire, sinon clé de traduction.
  static String resolve(ApiException e) =>
      e.message ?? (e.messageKey ?? 'errors.unknown').tr();
}
