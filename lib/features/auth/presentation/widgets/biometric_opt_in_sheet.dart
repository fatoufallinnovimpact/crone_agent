import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/biometric/biometric_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_primary_button.dart';
import 'biometric_ui.dart';

/// Bottom sheet "Activer Face ID / empreinte ?" proposée après la 1ʳᵉ connexion PIN.
class BiometricOptInSheet extends StatelessWidget {
  const BiometricOptInSheet({super.key, required this.type});

  final BiometricType? type;

  static Future<bool> show(BuildContext context, BiometricType? type) async {
    final res = await showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimens.radius24)),
      ),
      builder: (_) => BiometricOptInSheet(type: type),
    );
    return res ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final name = type.nameKey.tr();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.pagePadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: AppDimens.sheetHandleWidth,
              height: AppDimens.sheetHandleHeight,
              decoration: BoxDecoration(
                color: AppColors.keyboardBorder,
                borderRadius: BorderRadius.circular(AppDimens.radius8),
              ),
            ),
            const SizedBox(height: AppDimens.space24),
            Container(
              width: AppDimens.emptyIcon,
              height: AppDimens.emptyIcon,
              decoration: const BoxDecoration(
                color: AppColors.greenBg15,
                shape: BoxShape.circle,
              ),
              child: Icon(type.icon, color: AppColors.greenDark, size: AppDimens.icon32),
            ),
            const SizedBox(height: AppDimens.space16),
            Text(
              'biometric.optin_title'.tr(namedArgs: {'name': name}),
              textAlign: TextAlign.center,
              style: AppTextStyles.h2,
            ),
            const SizedBox(height: AppDimens.space8),
            Text(
              'biometric.optin_subtitle'.tr(namedArgs: {'name': name}),
              textAlign: TextAlign.center,
              style: AppTextStyles.hint,
            ),
            const SizedBox(height: AppDimens.space24),
            AppPrimaryButton(
              label: 'biometric.optin_enable'.tr(),
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: AppDimens.space12),
            AppPrimaryButton(
              label: 'biometric.optin_skip'.tr(),
              variant: AppButtonVariant.outline,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }
}
