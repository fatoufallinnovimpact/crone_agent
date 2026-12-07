import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';

enum AppButtonVariant { accent, primary, outline }

class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.variant = AppButtonVariant.accent,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final AppButtonVariant variant;
  final IconData? icon;

  Color get _bg => switch (variant) {
        AppButtonVariant.accent => AppColors.accent,
        AppButtonVariant.primary => AppColors.primary,
        AppButtonVariant.outline => AppColors.white,
      };

  Color get _fg => switch (variant) {
        AppButtonVariant.accent => AppColors.primary,
        AppButtonVariant.primary => AppColors.white,
        AppButtonVariant.outline => AppColors.primary,
      };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: AppDimens.buttonHeight,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _bg,
          foregroundColor: _fg,
          disabledBackgroundColor: AppColors.buttonDisabled,
          disabledForegroundColor: AppColors.grey,
          elevation: 0,
          side: variant == AppButtonVariant.outline
              ? const BorderSide(color: AppColors.pinBorder)
              : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.radiusPill),
          ),
        ),
        child: isLoading
            ? SizedBox(
                width: AppDimens.loaderButton,
                height: AppDimens.loaderButton,
                child: CircularProgressIndicator(
                  strokeWidth: AppDimens.strokeLoader,
                  color: _fg,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: AppDimens.icon20),
                    const SizedBox(width: AppDimens.space8),
                  ],
                  Text(label, style: AppTextStyles.button),
                ],
              ),
      ),
    );
  }
}
