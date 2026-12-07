import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';

/// Champ téléphone en lecture seule (+221) piloté par le clavier Crone.
class PhoneDisplayField extends StatelessWidget {
  const PhoneDisplayField({super.key, required this.phone});

  final String phone;

  @override
  Widget build(BuildContext context) {
    final complete = phone.length == AppConfig.phoneLength;
    return Container(
      height: AppDimens.inputHeight,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimens.radius12),
        border: Border.all(
          color: complete ? AppColors.accent : AppColors.pinBorder,
          width: AppDimens.borderThin,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.space14),
      child: Row(
        children: [
          const Text(
            AppConfig.countryFlag,
            style: TextStyle(fontSize: AppDimens.flagFont),
          ),
          const SizedBox(width: AppDimens.space8),
          Text(
            AppConfig.dialCode,
            style: AppTextStyles.body.copyWith(color: AppColors.dialCode),
          ),
          const SizedBox(width: AppDimens.space10),
          Container(
            width: AppDimens.divider,
            height: AppDimens.dialDivider,
            color: AppColors.pinBorder,
          ),
          const SizedBox(width: AppDimens.space10),
          Expanded(
            child: Text(
              phone.isEmpty ? 'login.phone_hint'.tr() : Formatters.localPhone(phone),
              style: phone.isEmpty
                  ? AppTextStyles.body.copyWith(color: AppColors.grey)
                  : AppTextStyles.body,
            ),
          ),
          if (phone.isNotEmpty)
            Text(
              '${phone.length}/${AppConfig.phoneLength}',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w500,
                color: complete ? AppColors.greenDark : AppColors.danger,
              ),
            ),
        ],
      ),
    );
  }
}
