import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Compte non agent (particulier / marchand) : accès refusé.
class AccessDeniedDialog extends StatelessWidget {
  const AccessDeniedDialog({super.key});

  static Future<void> show(BuildContext context) => showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const AccessDeniedDialog(),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radius16),
      ),
      title: Row(
        children: [
          const Icon(Icons.block, color: AppColors.danger, size: AppDimens.icon24),
          const SizedBox(width: AppDimens.space8),
          Expanded(child: Text('auth.unauthorized_title'.tr(), style: AppTextStyles.h3)),
        ],
      ),
      content: Text('auth.agent_only'.tr(), style: AppTextStyles.bodySmall),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimens.radius10),
            ),
          ),
          child: Text('common.ok'.tr()),
        ),
      ],
    );
  }
}
